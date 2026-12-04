import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const admin = require('firebase-admin');
const { validateDraft, buildPrompt, parseInput } = require('../src/listing');
const { generateListing } = require('../src/generateListing');
const { publishDish } = require('../src/publishDish');

if (!admin.apps.length) admin.initializeApp({ projectId: 'demo-tabkha' });
const db = admin.firestore();

const b64 = (s) => Buffer.from(s).toString('base64');
const goodModelAnswer = {
  titleEn: 'Stuffed Vine Leaves',
  titleAr: 'محشي ورق عنب',
  descEn: 'Vine leaves stuffed with rice and herbs.',
  descAr: 'ورق عنب محشي بالأرز والأعشاب.',
  price: 120,
  servings: 4,
  tags: ['Traditional', 'traditional', 'rice'],
  allergens: ['Gluten', 'unicorn'],
};

/** A fake model that records what it was asked. */
function fakeGemini(answer, { fail = false } = {}) {
  const calls = [];
  return {
    calls,
    async generate(req) {
      calls.push(req);
      if (fail) throw new Error('model down');
      return typeof answer === 'string' ? answer : JSON.stringify(answer);
    },
  };
}

const request = (over = {}) => ({ imageBase64: b64('image-bytes'), audioBase64: b64('audio-bytes'), ...over });
const deps = (gemini, over = {}) => ({ db, gemini, dailyCap: 3, now: new Date('2026-12-03T10:00:00Z'), ...over });

async function clear() {
  for (const col of ['vendors', 'dishes', 'llmUsage']) {
    const snap = await db.collection(col).get();
    await Promise.all(snap.docs.map((d) => d.ref.delete()));
  }
}
async function seedCook(status = 'verified', uid = 'cook1') {
  await db.collection('vendors').doc(uid).set({ uid, verificationStatus: status, isVerified: status === 'verified' });
}
const usage = async () => (await db.collection('llmUsage').doc('cook1_2026-12-03').get()).get('count') ?? 0;

beforeEach(clear);

// ---- validateDraft ----------------------------------------------------------

test('validateDraft cleans a good answer: lowercases, dedupes, drops unknown allergens', () => {
  const d = validateDraft(goodModelAnswer);
  assert.deepEqual(d.tags, ['traditional', 'rice']);
  assert.deepEqual(d.allergens, ['gluten']);
  assert.equal(d.price, 120);
  assert.equal(d.servings, 4);
});

test('validateDraft rounds the price and fixes bad servings', () => {
  const d = validateDraft({ ...goodModelAnswer, price: 99.999, servings: 0 });
  assert.equal(d.price, 100);
  assert.equal(d.servings, 1);
  assert.equal(validateDraft({ ...goodModelAnswer, servings: 500 }).servings, 50);
});

test('validateDraft accepts a draft with only one language filled in', () => {
  const d = validateDraft({ ...goodModelAnswer, titleEn: '', descEn: '' });
  assert.equal(d.titleAr, 'محشي ورق عنب');
});

for (const [name, bad] of [
  ['null', null],
  ['an array', []],
  ['no name', { ...goodModelAnswer, titleEn: ' ', titleAr: '' }],
  ['a zero price', { ...goodModelAnswer, price: 0 }],
  ['a negative price', { ...goodModelAnswer, price: -5 }],
  ['a text price', { ...goodModelAnswer, price: 'cheap' }],
  ['an absurd price', { ...goodModelAnswer, price: 1e9 }],
]) {
  test(`validateDraft rejects ${name}`, () => {
    assert.throws(() => validateDraft(bad), { code: 'internal' });
  });
}

// ---- input + prompt ---------------------------------------------------------

test('parseInput needs an image and a voice note or text', () => {
  assert.throws(() => parseInput({}), { code: 'invalid-argument' });
  assert.throws(() => parseInput({ imageBase64: b64('x') }), { code: 'invalid-argument' });
  assert.ok(parseInput({ imageBase64: b64('x'), text: 'koshary' }).text === 'koshary');
  assert.ok(parseInput({ imageBase64: b64('x'), audioBase64: b64('y') }).audio);
});

test('parseInput rejects oversized uploads', () => {
  const big = Buffer.alloc(5 * 1024 * 1024).toString('base64');
  assert.throws(() => parseInput({ imageBase64: big, text: 'x' }), { code: 'invalid-argument' });
});

test('the prompt carries the typed text and image labels', () => {
  const p = buildPrompt({ text: 'ملوخية بالأرز', labels: ['soup', 'rice'] });
  assert.match(p, /ملوخية بالأرز/);
  assert.match(p, /soup, rice/);
  assert.match(p, /JSON only/);
});

// ---- generateListing --------------------------------------------------------

test('a verified cook gets a validated draft; image and audio reach the model', async () => {
  await seedCook();
  const g = fakeGemini(goodModelAnswer);
  const draft = await generateListing(deps(g), 'cook1', request({ text: 'for four people', labels: ['rice'] }));
  assert.equal(draft.titleEn, 'Stuffed Vine Leaves');
  assert.equal(g.calls.length, 1);
  assert.equal(g.calls[0].image.toString(), 'image-bytes');
  assert.equal(g.calls[0].audio.toString(), 'audio-bytes');
  assert.match(g.calls[0].prompt, /for four people/);
  assert.equal(g.calls[0].schema.type, 'OBJECT');
  assert.equal((await db.collection('dishes').get()).size, 0, 'a draft is never written to dishes');
});

test('works with typed text and no audio', async () => {
  await seedCook();
  const g = fakeGemini(goodModelAnswer);
  await generateListing(deps(g), 'cook1', { imageBase64: b64('i'), text: 'koshary' });
  assert.equal(g.calls[0].audio, null);
});

for (const status of ['pending', 'rejected', 'suspended']) {
  test(`a ${status} cook is refused and the model is never called`, async () => {
    await seedCook(status);
    const g = fakeGemini(goodModelAnswer);
    await assert.rejects(generateListing(deps(g), 'cook1', request()), { code: 'permission-denied' });
    assert.equal(g.calls.length, 0);
  });
}

test('someone with no kitchen at all is refused', async () => {
  const g = fakeGemini(goodModelAnswer);
  await assert.rejects(generateListing(deps(g), 'nobody', request()), { code: 'permission-denied' });
});

test('the daily cap stops the fourth call and costs nothing extra', async () => {
  await seedCook();
  const g = fakeGemini(goodModelAnswer);
  for (let i = 0; i < 3; i++) await generateListing(deps(g), 'cook1', request());
  await assert.rejects(generateListing(deps(g), 'cook1', request()), { code: 'resource-exhausted' });
  assert.equal(g.calls.length, 3);
  assert.equal(await usage(), 3);
});

test('the cap resets the next day', async () => {
  await seedCook();
  const g = fakeGemini(goodModelAnswer);
  for (let i = 0; i < 3; i++) await generateListing(deps(g), 'cook1', request());
  const tomorrow = new Date('2026-12-04T09:00:00Z');
  await generateListing(deps(g, { now: tomorrow }), 'cook1', request());
});

test('invalid input does not use up the allowance', async () => {
  await seedCook();
  await assert.rejects(generateListing(deps(fakeGemini(goodModelAnswer)), 'cook1', { imageBase64: b64('x') }), {
    code: 'invalid-argument',
  });
  assert.equal(await usage(), 0);
});

test('a model outage is reported as unavailable and the call is given back', async () => {
  await seedCook();
  await assert.rejects(generateListing(deps(fakeGemini(null, { fail: true })), 'cook1', request()), {
    code: 'unavailable',
  });
  assert.equal(await usage(), 0);
});

test('non-JSON model output is rejected and the call is given back', async () => {
  await seedCook();
  await assert.rejects(generateListing(deps(fakeGemini('Sure! Here is your dish')), 'cook1', request()), {
    code: 'internal',
  });
  assert.equal(await usage(), 0);
});

test('JSON that fails the schema (no price) is rejected and the call is given back', async () => {
  await seedCook();
  const { price, ...noPrice } = goodModelAnswer;
  await assert.rejects(generateListing(deps(fakeGemini(noPrice)), 'cook1', request()), { code: 'internal' });
  assert.equal(await usage(), 0);
});

// ---- publishDish ------------------------------------------------------------

const draft = () => ({ ...validateDraft(goodModelAnswer) });

test('publish creates a visible dish owned by the cook', async () => {
  await seedCook();
  const { id } = await publishDish(db, 'cook1', draft());
  const dish = (await db.collection('dishes').doc(id).get()).data();
  assert.equal(dish.id, id);
  assert.equal(dish.vendorId, 'cook1');
  assert.equal(dish.vendorVerified, true);
  assert.equal(dish.isAvailable, true);
  assert.equal(dish.titleEn, 'Stuffed Vine Leaves');
  assert.equal(dish.photoUrl, null);
});

test('publish ignores ids and flags the client tries to set', async () => {
  await seedCook();
  const { id } = await publishDish(db, 'cook1', { ...draft(), vendorId: 'someone-else', vendorVerified: false, id: 'x' });
  const dish = (await db.collection('dishes').doc(id).get()).data();
  assert.equal(dish.vendorId, 'cook1');
  assert.equal(dish.vendorVerified, true);
  assert.notEqual(id, 'x');
});

test('publish accepts a photo from the cook own folder only', async () => {
  await seedCook();
  const own = 'https://firebasestorage.googleapis.com/v0/b/x/o/dishes%2Fcook1%2Fa.jpg?alt=media';
  const { id } = await publishDish(db, 'cook1', { ...draft(), photoUrl: own });
  assert.equal((await db.collection('dishes').doc(id).get()).get('photoUrl'), own);
  const other = 'https://firebasestorage.googleapis.com/v0/b/x/o/dishes%2Fcook2%2Fa.jpg?alt=media';
  await assert.rejects(publishDish(db, 'cook1', { ...draft(), photoUrl: other }), { code: 'invalid-argument' });
});

test('publish re-validates what the device sends', async () => {
  await seedCook();
  await assert.rejects(publishDish(db, 'cook1', { ...draft(), price: -1 }), { code: 'invalid-argument' });
  await assert.rejects(publishDish(db, 'cook1', { ...draft(), titleEn: '', titleAr: '' }), { code: 'invalid-argument' });
  assert.equal((await db.collection('dishes').get()).size, 0);
});

test('publish is refused for cooks who are not verified', async () => {
  await seedCook('pending');
  await assert.rejects(publishDish(db, 'cook1', draft()), { code: 'permission-denied' });
});
