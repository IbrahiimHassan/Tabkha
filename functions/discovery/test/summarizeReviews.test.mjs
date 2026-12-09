import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { FakeFirestore, fakeGemini, quietLog } from './fakes.mjs';

const require = createRequire(import.meta.url);
const { handleReviewCreated } = require('../src/summarizeReviews');
const { formatSummary } = require('../src/summary');

const NOW = new Date('2026-12-05T10:00:00Z');
const GOOD = {
  highlights: ['Generous portions.', 'Arrives hot.'],
  goodToKnow: ['Pickup can be slow on Fridays.'],
};
const GOOD_TEXT = formatSummary(GOOD);

let db;
let log;
beforeEach(() => {
  db = new FakeFirestore();
  log = quietLog();
});

const stats = (vendorId = 'cook1') => db.read(`vendorStats/${vendorId}`);

/** Adds review [n] (doc + trigger), as Firestore would. */
async function addReview(gemini, n, { vendorId = 'cook1', rating = 5, comment = `Review ${n}`, now = NOW } = {}) {
  const orderId = `order_${vendorId}_${n}`;
  const review = {
    id: orderId,
    orderId,
    customerId: `cust${n}`,
    vendorId,
    rating,
    comment,
    createdAt: new Date(NOW.getTime() + n * 1000),
  };
  db.seed(`reviews/${orderId}`, review);
  return handleReviewCreated({ db, gemini, now, log }, orderId, review);
}

test('every review updates ratingAvg and ratingCount in a transaction', async () => {
  const gemini = fakeGemini(GOOD);
  await addReview(gemini, 1, { rating: 5 });
  await addReview(gemini, 2, { rating: 4 });
  const r = await addReview(gemini, 3, { rating: 3 });
  assert.deepEqual(r, { ratingAvg: 4, ratingCount: 3, summary: 'not-due' });
  const s = stats();
  assert.equal(s.ratingCount, 3);
  assert.equal(s.ratingAvg, 4);
  assert.equal(s.ratingSum, 12);
  assert.equal(s.vendorId, 'cook1');
  assert.equal(db.transactions, 3);
  assert.equal(gemini.calls.length, 0);
});

test('existing app stats (no ratingSum) are continued, not reset', async () => {
  db.seed('vendorStats/cook1', {
    vendorId: 'cook1',
    ratingAvg: 5,
    ratingCount: 1,
    reviewSummary: 'Old summary',
    summaryAt: new Date('2026-11-29'),
  });
  await addReview(fakeGemini(GOOD), 2, { rating: 3 });
  const s = stats();
  assert.equal(s.ratingCount, 2);
  assert.equal(s.ratingAvg, 4);
  assert.equal(s.reviewSummary, 'Old summary');
});

test('Gemini is called only when the count reaches 5, 10, 15', async () => {
  const gemini = fakeGemini(GOOD);
  const due = [];
  for (let n = 1; n <= 16; n++) {
    const r = await addReview(gemini, n);
    if (r.summary === 'written') due.push(n);
  }
  assert.deepEqual(due, [5, 10, 15]);
  assert.equal(gemini.calls.length, 3);
  assert.equal(stats().summaryForCount, 15);
});

test('at 5 reviews: reads her latest reviews and writes the formatted summary', async () => {
  const gemini = fakeGemini(GOOD);
  await addReview(gemini, 1, { vendorId: 'other', comment: 'Other cook, must not appear' });
  for (let n = 1; n <= 5; n++) await addReview(gemini, n, { comment: n === 3 ? '' : `Comment ${n}` });

  const s = stats();
  assert.equal(s.reviewSummary, GOOD_TEXT);
  assert.deepEqual(s.summaryAt, NOW);
  assert.equal(s.summaryForCount, 5);
  assert.equal(s.summaryCallsToday, 1);

  const prompt = gemini.calls[0].prompt;
  assert.ok(prompt.indexOf('Comment 5') < prompt.indexOf('Comment 1'), 'newest first');
  assert.ok(!prompt.includes('Other cook'), "only this cook's reviews");
  assert.ok(!prompt.includes('"comment":""'), 'empty comments skipped');
  assert.deepEqual(gemini.calls[0].schema.required, ['highlights', 'goodToKnow']);
});

test('invalid JSON keeps the old summary and logs without review text', async () => {
  db.seed('vendorStats/cook1', { vendorId: 'cook1', reviewSummary: 'Old summary', summaryAt: new Date('2026-11-29') });
  const gemini = fakeGemini('Sure! Here is a summary: tasty food');
  let r;
  for (let n = 1; n <= 5; n++) r = await addReview(gemini, n, { comment: `Secret detail ${n}` });
  assert.equal(r.summary, 'failed');
  const s = stats();
  assert.equal(s.reviewSummary, 'Old summary');
  assert.deepEqual(s.summaryAt, new Date('2026-11-29'));
  assert.equal(s.ratingCount, 5, 'ratings are still counted');
  assert.equal(log.lines.error.length, 1);
  assert.match(log.lines.error[0], /kept the old summary for vendor cook1: invalid model answer/);
  assert.ok(!log.lines.error[0].includes('Secret detail'));
});

test('a schema mismatch or a model error also keeps the old summary', async () => {
  for (const gemini of [fakeGemini({ highlights: 'one string', goodToKnow: [] }), fakeGemini(GOOD, { fail: true })]) {
    db = new FakeFirestore();
    db.seed('vendorStats/cook1', { reviewSummary: 'Old summary' });
    let r;
    for (let n = 1; n <= 5; n++) r = await addReview(gemini, n);
    assert.equal(r.summary, 'failed');
    assert.equal(stats().reviewSummary, 'Old summary');
    assert.equal(stats().summaryForCount, undefined);
  }
});

test('a failed review query keeps the old summary', async () => {
  db.seed('vendorStats/cook1', { reviewSummary: 'Old summary' });
  const gemini = fakeGemini(GOOD);
  for (let n = 1; n <= 4; n++) await addReview(gemini, n);
  db.failQueries = true;
  const r = await addReview(gemini, 5);
  assert.equal(r.summary, 'failed');
  assert.equal(gemini.calls.length, 0);
  assert.equal(stats().reviewSummary, 'Old summary');
});

test('no written comments: nothing to summarize, no model call', async () => {
  const gemini = fakeGemini(GOOD);
  let r;
  for (let n = 1; n <= 5; n++) r = await addReview(gemini, n, { comment: '' });
  assert.equal(r.summary, 'no-comments');
  assert.equal(gemini.calls.length, 0);
  assert.equal(stats().reviewSummary, undefined);
});

test('a retried trigger for the same review is not counted twice', async () => {
  const gemini = fakeGemini(GOOD);
  const review = { orderId: 'o1', vendorId: 'cook1', rating: 5, comment: 'Great', createdAt: NOW };
  db.seed('reviews/o1', review);
  await handleReviewCreated({ db, gemini, now: NOW, log }, 'o1', review);
  const again = await handleReviewCreated({ db, gemini, now: NOW, log }, 'o1', review);
  assert.deepEqual(again, { skipped: 'duplicate' });
  assert.equal(stats().ratingCount, 1);
});

test('invalid reviews are skipped without touching stats', async () => {
  const gemini = fakeGemini(GOOD);
  for (const bad of [
    { vendorId: 'cook1', rating: 6 },
    { vendorId: 'cook1', rating: 4.5 },
    { vendorId: '', rating: 5 },
    { rating: 5 },
  ]) {
    const r = await handleReviewCreated({ db, gemini, now: NOW, log }, 'x', bad);
    assert.deepEqual(r, { skipped: 'invalid-review' });
  }
  assert.equal(stats(), undefined);
});

test('daily cap: at most 3 summaries per cook per UTC day', async () => {
  const gemini = fakeGemini(GOOD);
  const outcomes = [];
  for (let n = 1; n <= 20; n++) {
    const r = await addReview(gemini, n);
    if (n % 5 === 0) outcomes.push(r.summary);
  }
  assert.deepEqual(outcomes, ['written', 'written', 'written', 'capped']);
  assert.equal(gemini.calls.length, 3);
  assert.equal(stats().summaryForCount, 15);

  // Next day the counter starts again.
  const tomorrow = new Date('2026-12-06T09:00:00Z');
  for (let n = 21; n <= 24; n++) await addReview(gemini, n, { now: tomorrow });
  const r = await addReview(gemini, 25, { now: tomorrow });
  assert.equal(r.summary, 'written');
  assert.equal(stats().summaryForCount, 25);
});

test('an older summary never overwrites a newer one', async () => {
  const gemini = fakeGemini(GOOD);
  for (let n = 1; n <= 4; n++) await addReview(gemini, n);
  // A summary for 10 reviews landed first (another trigger instance).
  db.seed('vendorStats/cook1', { ...stats(), reviewSummary: 'Newer', summaryForCount: 10 });
  const r = await addReview(gemini, 5);
  assert.equal(r.summary, 'stale');
  assert.equal(stats().reviewSummary, 'Newer');
});
