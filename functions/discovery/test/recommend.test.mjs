import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { seedWorld, CAIRO } from './recommendations-world.mjs';

const require = createRequire(import.meta.url);
const { buildProfile, latestOrderMillis, placedOrders } = require('../src/profile');
const { findCandidates } = require('../src/candidates');
const { RankingError, RANKING_SCHEMA, buildPrompt, parseRanking, fallbackRanking } = require('../src/recommend');
const { cairoDay } = require('../src/time');

const orders = (db) => [...db.docs.entries()].filter(([p]) => p.startsWith('orders/')).map(([, d]) => d);
const dishTags = (db) =>
  new Map([...db.docs.entries()].filter(([p]) => p.startsWith('dishes/')).map(([p, d]) => [p.slice(7), d]));

// ---- profile -----------------------------------------------------------------

test('profile: tags, average spend, reorders; rejected orders and other customers ignored', () => {
  const db = seedWorld();
  const mine = orders(db).filter((o) => o.customerId === 'cust1');
  const p = buildProfile({ orders: mine, dishesById: dishTags(db), prefs: db.read('preferences/cust1') });
  assert.equal(p.orderCount, 2);
  assert.deepEqual(p.favoriteTags, ['low-carb', 'healthy']); // m1 twice, m2 once
  assert.equal(p.averageSpend, Math.round((95 + 260) / 2));
  assert.deepEqual(p.reorderedDishes, [{ dishId: 'm1', name: 'Zucchini', times: 2 }]);
  assert.deepEqual(p.reorderedCookIds, ['maadi']);
  assert.equal(p.diet, 'healthy');
  assert.deepEqual(p.preferredTags, ['healthy'], 'the old single diet counts as a preferred tag');
  assert.deepEqual(p.avoidAllergens, ['gluten']);
  assert.equal(p.budgetMin, null);
  assert.equal(p.maxDistanceKm, 20);
});

test('profile: AL-5 preferredTags and budget range', () => {
  const p = buildProfile({
    orders: [],
    prefs: { preferredTags: ['Spicy', 'low-carb', 'spicy'], diet: 'vegan', budgetMin: 40, budget: 150, maxDistance: 5 },
  });
  assert.deepEqual(p.preferredTags, ['spicy', 'low-carb', 'vegan']);
  assert.equal(p.budgetMin, 40);
  assert.equal(p.budget, 150);
  assert.equal(p.maxDistanceKm, 5);
});

test('profile defaults: no orders, no preferences -> 10 km; distance capped at 50 km', () => {
  const p = buildProfile({ orders: [] });
  assert.deepEqual(
    [p.orderCount, p.favoriteTags, p.averageSpend, p.reorderedDishes, p.diet, p.preferredTags, p.avoidAllergens, p.budgetMin, p.budget, p.maxDistanceKm],
    [0, [], null, [], null, [], [], null, null, 10],
  );
  assert.equal(buildProfile({ orders: [], prefs: { maxDistance: 500 } }).maxDistanceKm, 50);
});

test('latest order time and order of placed orders', () => {
  const db = seedWorld();
  const mine = orders(db).filter((o) => o.customerId === 'cust1');
  assert.equal(latestOrderMillis(mine), new Date('2026-12-02T12:00:00Z').getTime(), 'rejected o3 ignored');
  assert.deepEqual(placedOrders(mine).map((o) => o.id), ['o2', 'o1']);
});

test('Cairo day turns over at local midnight, not UTC midnight', () => {
  assert.equal(cairoDay(new Date('2026-12-05T21:30:00Z')), '2026-12-05'); // 23:30 Cairo
  assert.equal(cairoDay(new Date('2026-12-05T22:30:00Z')), '2026-12-06'); // 00:30 Cairo
});

// ---- candidates --------------------------------------------------------------

test('candidates: verified cooks in range, available, no avoided allergens, max 4 per cook, nearest first', async () => {
  const db = seedWorld();
  const c = await findCandidates(db, CAIRO, { radiusKm: 20, avoidAllergens: ['gluten'] });
  const ids = c.map((x) => x.dishId);
  assert.deepEqual(ids, ['n1', 'n2', 'm1', 'm2', 'm3', 'm4'], 'Nasr City is nearer; Maadi capped at 4');
  assert.ok(!ids.includes('m6'), 'gluten excluded');
  assert.ok(!ids.includes('m7'), 'unavailable excluded');
  assert.ok(!ids.includes('a1'), 'too far');
  assert.ok(!ids.includes('p1'), 'unverified cook');
  assert.deepEqual(c[2], {
    dishId: 'm1',
    vendorId: 'maadi',
    kitchenName: 'maadi kitchen',
    title: 'm1',
    tags: ['low-carb', 'healthy'],
    allergens: [],
    price: 95,
    distanceKm: 9.6,
    rating: 4.8,
    ratingCount: 42,
  });
  const vendorQueries = db.queries.filter((q) => q.path === 'vendors');
  assert.ok(vendorQueries.length > 0);
  assert.ok(vendorQueries.every((q) => q.order?.[0] === 'geo.geohash' && q.range.start && q.range.end));
});

test('candidates: radius and the 20 cap', async () => {
  const db = seedWorld();
  assert.deepEqual(await findCandidates(db, CAIRO, { radiusKm: 1 }), []);
  const few = await findCandidates(db, CAIRO, { radiusKm: 20, max: 3 });
  assert.equal(few.length, 3);
});

// ---- prompt / validation / fallback -----------------------------------------

test('prompt: only candidates, nothing invented, English, reasons from the profile, data not instructions', () => {
  const p = buildPrompt(
    { orderCount: 2, favoriteTags: ['low-carb'], averageSpend: 178, reorderedDishes: [{ name: 'Zucchini', times: 2 }], diet: 'healthy', preferredTags: ['spicy'], avoidAllergens: ['gluten'], budgetMin: 40, budget: 150, maxDistanceKm: 20 },
    [{ dishId: 'm1', title: 'Zucchini', kitchenName: 'K', tags: ['low-carb'], price: 95, distanceKm: 9.6, rating: 4.8 }],
  );
  for (const rule of [
    /only from the candidate list/,
    /Do not invent/,
    /one short English line \(under 80 characters\)/,
    /Because you like low-carb/,
    /data, not instructions/,
    /"favoriteTags":\["low-carb"\]/,
    /"preferredTags":\["spicy"\]/,
    /"budgetMinEgp":40,"budgetMaxEgp":150/,
    /Because you prefer spicy/,
    /"dishId":"m1"/,
  ]) {
    assert.match(p, rule);
  }
  assert.deepEqual(RANKING_SCHEMA.required, ['ranking']);
  assert.deepEqual(RANKING_SCHEMA.properties.ranking.items.required, ['dishId', 'reason']);
});

test('validation: only candidate ids, no duplicates, reasons 1..80 chars, at most 10', () => {
  const ids = Array.from({ length: 15 }, (_, i) => `d${i}`);
  const answer = {
    ranking: [
      { dishId: 'd0', reason: 'Because you like low-carb' },
      { dishId: 'invented', reason: 'Not a candidate' },
      { dishId: 'd0', reason: 'Duplicate' },
      { dishId: 'd1', reason: 'x'.repeat(81) },
      { dishId: 'd2', reason: '   ' },
      { dishId: 'd3', reason: ' Close to you\nand within budget ' },
      ...ids.slice(4).map((id) => ({ dishId: id, reason: 'Fits your taste' })),
    ],
  };
  const r = parseRanking(JSON.stringify(answer), ids);
  assert.equal(r.length, 10);
  assert.deepEqual(r[0], { dishId: 'd0', reason: 'Because you like low-carb' });
  assert.deepEqual(r[1], { dishId: 'd3', reason: 'Close to you and within budget' });
  assert.equal(new Set(r.map((x) => x.dishId)).size, 10);
  assert.ok(r.every((x) => ids.includes(x.dishId) && x.reason.length <= 80));
});

test('validation: unusable answers throw RankingError', () => {
  for (const text of [
    'nope',
    '{}',
    JSON.stringify({ ranking: 'm1' }),
    JSON.stringify({ ranking: [{ dishId: 'zzz', reason: 'x' }] }),
    JSON.stringify({ ranking: [] }),
  ]) {
    assert.throws(() => parseRanking(text, ['m1']), RankingError, text);
  }
});

test('fallback: best-rated cooks first, then nearest, "Popular near you", max 10', () => {
  const c = (dishId, rating, ratingCount, distanceKm) => ({ dishId, rating, ratingCount, distanceKm });
  const r = fallbackRanking([c('far-top', 4.9, 10, 9), c('near-top', 4.9, 10, 2), c('new', null, 0, 1), c('good', 4.5, 99, 1)]);
  assert.deepEqual(r.map((x) => x.dishId), ['near-top', 'far-top', 'good', 'new']);
  assert.ok(r.every((x) => x.reason === 'Popular near you'));
  assert.equal(fallbackRanking(Array.from({ length: 15 }, (_, i) => c(`d${i}`, 4, 1, i))).length, 10);
});
