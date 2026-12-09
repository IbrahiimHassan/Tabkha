import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { fakeGemini, quietLog } from './fakes.mjs';
import { seedWorld, addOrder, CAIRO } from './recommendations-world.mjs';

const require = createRequire(import.meta.url);
const { getRecommendations, DAILY_GEMINI_CAP } = require('../src/getRecommendations');

const NOW = new Date('2026-12-05T10:00:00Z'); // 12:00 Cairo
const GOOD = {
  ranking: [
    { dishId: 'm2', reason: 'Because you like low-carb' },
    { dishId: 'n2', reason: 'Healthy and close to you' },
    { dishId: 'm1', reason: 'You have ordered it twice' },
  ],
};

const call = (db, gemini, { uid = 'cust1', now = NOW, data = CAIRO, log = quietLog() } = {}) =>
  getRecommendations({ db, gemini, now, log }, uid, data);

test('only signed-in customers with a valid location', async () => {
  const db = seedWorld();
  const g = fakeGemini(GOOD);
  await assert.rejects(call(db, g, { uid: null }), { code: 'unauthenticated' });
  await assert.rejects(call(db, g, { uid: 'cook1' }), { code: 'permission-denied' });
  await assert.rejects(call(db, g, { uid: 'nobody' }), { code: 'permission-denied' });
  for (const data of [{}, { lat: 'x', lng: 31 }, { lat: 95, lng: 31 }, { lat: 30, lng: 200 }, null]) {
    await assert.rejects(call(db, g, { data }), { code: 'invalid-argument' }, JSON.stringify(data));
  }
  assert.equal(g.calls.length, 0);
});

test('with orders: Gemini ranks the candidates and the doc has the app model shape', async () => {
  const db = seedWorld();
  const g = fakeGemini(GOOD);
  const r = await call(db, g);
  assert.equal(r.source, 'gemini');
  assert.equal(g.calls.length, 1);
  assert.match(g.calls[0].prompt, /"favoriteTags":\["low-carb","healthy"\]/);
  assert.ok(!g.calls[0].prompt.includes('"dishId":"m6"'), 'avoided allergen never offered');

  const doc = db.read('recommendations/cust1');
  assert.equal(doc.uid, 'cust1');
  assert.deepEqual(doc.ranking, GOOD.ranking);
  assert.ok(doc.ranking.every((x) => Object.keys(x).sort().join() === 'dishId,reason'));
  assert.deepEqual(doc.generatedAt, NOW);
  assert.equal(doc.source, 'gemini');
  assert.deepEqual(doc.basedOnLatestOrderAt, new Date('2026-12-02T12:00:00Z'));
  assert.equal(doc.geminiCallsToday, 1);
});

test('a new customer gets "Popular near you" by rating and distance, without Gemini', async () => {
  const db = seedWorld({ withOrders: false });
  const g = fakeGemini(GOOD);
  const r = await call(db, g);
  assert.equal(r.source, 'popular');
  assert.equal(g.calls.length, 0);
  const doc = db.read('recommendations/cust1');
  assert.deepEqual(doc.ranking.slice(0, 3).map((x) => x.dishId), ['n1', 'n2', 'm1'], 'Nasr 4.9 before Maadi 4.8');
  assert.ok(doc.ranking.every((x) => x.reason === 'Popular near you'));
  assert.ok(doc.ranking.length <= 10);
});

test('cache: same Cairo day and no new order -> returned without Gemini', async () => {
  const db = seedWorld();
  const g = fakeGemini(GOOD);
  await call(db, g);
  const again = await call(db, g, { now: new Date('2026-12-05T20:00:00Z') });
  assert.equal(again.source, 'cache');
  assert.deepEqual(again.ranking, GOOD.ranking);
  assert.equal(g.calls.length, 1);
});

test('cache is refreshed after a new order, or on a new Cairo day', async () => {
  const db = seedWorld();
  const g = fakeGemini(GOOD);
  await call(db, g);
  addOrder(db, 'o9', new Date('2026-12-05T11:00:00Z'));
  assert.equal((await call(db, g, { now: new Date('2026-12-05T12:00:00Z') })).source, 'gemini');
  assert.equal(g.calls.length, 2);

  // 23:30 -> 00:30 Cairo is a new day even though UTC still says the 5th.
  const db2 = seedWorld();
  const g2 = fakeGemini(GOOD);
  await call(db2, g2, { now: new Date('2026-12-05T21:30:00Z') });
  assert.equal((await call(db2, g2, { now: new Date('2026-12-05T22:30:00Z') })).source, 'gemini');
  assert.equal(g2.calls.length, 2);
});

test(`at most ${DAILY_GEMINI_CAP} Gemini calls per customer per Cairo day; then the old ranking stays`, async () => {
  const db = seedWorld();
  const g = fakeGemini(GOOD);
  const sources = [];
  for (let i = 0; i < 5; i++) {
    addOrder(db, `new${i}`, new Date(NOW.getTime() + i * 60000)); // invalidate the cache each time
    sources.push((await call(db, g, { now: new Date(NOW.getTime() + i * 60000 + 1000) })).source);
  }
  assert.deepEqual(sources, ['gemini', 'gemini', 'gemini', 'capped', 'capped']);
  assert.equal(g.calls.length, 3);
  assert.deepEqual(db.read('recommendations/cust1').ranking, GOOD.ranking);

  const tomorrow = new Date('2026-12-06T10:00:00Z');
  addOrder(db, 'next', tomorrow);
  assert.equal((await call(db, g, { now: new Date(tomorrow.getTime() + 1000) })).source, 'gemini');
});

test('Gemini failure or an invalid answer keeps the previous doc', async () => {
  for (const bad of [fakeGemini(GOOD, { fail: true }), fakeGemini('not json'), fakeGemini({ ranking: [{ dishId: 'invented', reason: 'x' }] })]) {
    const db = seedWorld();
    db.seed('recommendations/cust1', {
      uid: 'cust1',
      ranking: [{ dishId: 'm1', reason: 'Old reason' }],
      generatedAt: new Date('2026-12-01T10:00:00Z'),
    });
    const log = quietLog();
    const r = await call(db, bad, { log });
    assert.equal(r.source, 'kept');
    assert.deepEqual(db.read('recommendations/cust1').ranking, [{ dishId: 'm1', reason: 'Old reason' }]);
    assert.deepEqual(db.read('recommendations/cust1').generatedAt, new Date('2026-12-01T10:00:00Z'));
    assert.equal(log.lines.error.length, 1);
  }
});

test('Gemini failure with no previous doc writes the no-model ranking', async () => {
  const db = seedWorld();
  const r = await call(db, fakeGemini(GOOD, { fail: true }));
  assert.equal(r.source, 'popular');
  const doc = db.read('recommendations/cust1');
  assert.equal(doc.source, 'popular');
  assert.ok(doc.ranking.length > 0 && doc.ranking.every((x) => x.reason === 'Popular near you'));
});

test('no cooks nearby: an empty ranking, no Gemini', async () => {
  const db = seedWorld();
  const g = fakeGemini(GOOD);
  const r = await call(db, g, { data: { lat: 24.09, lng: 32.9 } }); // Aswan
  assert.equal(r.source, 'none-nearby');
  assert.deepEqual(db.read('recommendations/cust1').ranking, []);
  assert.equal(g.calls.length, 0);
});
