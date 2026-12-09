import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { nextStats, crossedThreshold, isValidRating, callsToday, dayKey } = require('../src/stats');

test('ratings must be whole stars 1..5', () => {
  for (const ok of [1, 3, 5]) assert.equal(isValidRating(ok), true, String(ok));
  for (const bad of [0, 6, 4.5, '5', null, undefined, NaN]) assert.equal(isValidRating(bad), false, String(bad));
});

test('first rating starts the stats', () => {
  assert.deepEqual(nextStats(undefined, 4), { ratingSum: 4, ratingCount: 1, ratingAvg: 4 });
  assert.deepEqual(nextStats({}, 5), { ratingSum: 5, ratingCount: 1, ratingAvg: 5 });
});

test('running average is exact (sum-based) and rounded to 2 decimals', () => {
  let s = {};
  for (const r of [5, 4, 4]) s = nextStats(s, r);
  assert.deepEqual(s, { ratingSum: 13, ratingCount: 3, ratingAvg: 4.33 });
  s = nextStats(s, 2);
  assert.deepEqual(s, { ratingSum: 15, ratingCount: 4, ratingAvg: 3.75 });
});

test('docs without ratingSum (app seed) are rebuilt from avg * count', () => {
  assert.deepEqual(nextStats({ ratingAvg: 5, ratingCount: 1 }, 3), { ratingSum: 8, ratingCount: 2, ratingAvg: 4 });
  assert.deepEqual(nextStats({ ratingAvg: 4.8, ratingCount: 42 }, 5), {
    ratingSum: 207, // round(4.8 * 42) = 202, + 5
    ratingCount: 43,
    ratingAvg: 4.81,
  });
});

test('threshold: only when the count moves onto 5, 10, 15 ...', () => {
  const crossings = [];
  for (let n = 1; n <= 16; n++) if (crossedThreshold(n - 1, n)) crossings.push(n);
  assert.deepEqual(crossings, [5, 10, 15]);
  assert.equal(crossedThreshold(5, 5), false);
  assert.equal(crossedThreshold(4, 9), true);
  assert.equal(crossedThreshold(10, 3), false);
});

test('daily counter resets on a new UTC day', () => {
  const now = new Date('2026-12-05T10:00:00Z');
  assert.equal(dayKey(now), '2026-12-05');
  assert.equal(callsToday({ summaryDay: '2026-12-05', summaryCallsToday: 2 }, now), 2);
  assert.equal(callsToday({ summaryDay: '2026-12-04', summaryCallsToday: 3 }, now), 0);
  assert.equal(callsToday(undefined, now), 0);
});
