const {test} = require('node:test');
const assert = require('node:assert/strict');
const {Timestamp} = require('firebase-admin/firestore');
const {SubscriptionService} = require('../lib/subscriptions/service');
const {AutoCancelService, UNANSWERED_ORDER_MS} = require('../lib/orders/auto_cancel');
const {OrderStatusService} = require('../lib/orders/service');
const {WeeklyInsightService, previousInsightWeek, insightMetrics} = require('../lib/insights/service');
const {FakeFirestore} = require('./fake-firestore.cjs');

const NOW = new Date('2026-12-07T07:00:00Z');
const stamp = value => Timestamp.fromDate(new Date(value));
const week = previousInsightWeek(NOW);

function setup() {
  const db = new FakeFirestore();
  db.seed('users/cook', {role: 'cook', language: 'en'});
  db.seed('users/customer', {role: 'customer'});
  db.seed('vendors/cook', {isVerified: true, verificationStatus: 'verified'});
  db.seed('subscriptions/cook', {vendorId: 'cook', plan: 'premium', status: 'simulated', renewsAt: null});
  const make = (createdAt, overrides = {}) => ({vendorId: 'cook', customerId: 'private-customer-id',
    createdAt: stamp(createdAt), status: 'delivered', subtotal: 100,
    items: [{dishId: 'dish', name: 'Koshari', quantity: 2}], ...overrides});
  db.seed('orders/one', make('2026-12-01T12:00:00Z'));
  db.seed('orders/two', make('2026-12-01T13:00:00Z', {status: 'rated', subtotal: 120,
    items: [{dishId: 'other', name: 'Mahshi', quantity: 1}]}));
  db.seed('orders/cancelled', make('2026-12-02T12:00:00Z', {status: 'cancelled'}));
  db.seed('orders/foreign', make('2026-12-01T12:00:00Z', {vendorId: 'other', subtotal: 999999}));
  db.seed('orders/too-old', make('2026-11-20T12:00:00Z'));
  db.seed('orders/new-week', make('2026-12-06T22:00:00Z'));
  const prompts = [];
  const generate = async (metrics, language) => {prompts.push({metrics, language}); return 'Koshari sold best. Tuesday was busiest.';};
  return {db, prompts, service: new WeeklyInsightService(db, generate, () => NOW)};
}

test('premium callable rejects an unauthenticated request', async () => {
  const {setSimulatedPlan} = require('../lib/index');
  await assert.rejects(setSimulatedPlan.run({data: {plan: 'premium'}}), {code: 'unauthenticated'});
});

test('simulated activation and downgrade use caller identity and preserve the frozen schema', async () => {
  const {db} = setup();
  db.seed('subscriptions/cook', {vendorId: 'cook', plan: 'free', status: 'active', renewsAt: null});
  const service = new SubscriptionService(db);
  await assert.rejects(service.setSimulatedPlan('cook', {plan: 'premium', vendorId: 'other'}), {code: 'permission-denied'});
  await service.setSimulatedPlan('cook', {plan: 'premium', vendorId: 'cook', status: 'active', renewsAt: NOW});
  assert.deepEqual(db.data.get('subscriptions/cook'), {vendorId: 'cook', plan: 'premium', status: 'simulated', renewsAt: null});
  await service.setSimulatedPlan('cook', {plan: 'free'});
  assert.equal(db.data.get('subscriptions/cook').plan, 'free');
  assert.equal(db.data.has('subscriptions/other'), false);
  assert.equal(db.data.has('payments/cook'), false);
});

test('non-cooks, missing kitchens, invalid plans and managed Premium cannot simulate', async () => {
  const {db} = setup();
  const service = new SubscriptionService(db);
  await assert.rejects(service.setSimulatedPlan('customer', {plan: 'premium'}), {code: 'permission-denied'});
  db.data.delete('vendors/cook');
  await assert.rejects(service.setSimulatedPlan('cook', {plan: 'premium'}), {code: 'permission-denied'});
  db.seed('vendors/cook', {});
  for (const value of [null, {}, {plan: 1}, {plan: 'paid'}]) {
    await assert.rejects(service.setSimulatedPlan('cook', value), {code: 'invalid-argument'});
  }
  db.seed('subscriptions/cook', {plan: 'premium', status: 'active'});
  await assert.rejects(service.setSimulatedPlan('cook', {plan: 'free'}), {code: 'failed-precondition'});
});

function placed(db, id, ageMs, overrides = {}) {
  const at = Timestamp.fromMillis(NOW.getTime() - ageMs);
  db.seed(`orders/${id}`, {customerId: 'customer', vendorId: 'cook', deliveryType: 'pickup',
    status: 'placed', createdAt: at, statusHistory: [{status: 'placed', at, by: 'customer'}], ...overrides});
}

test('auto-cancel handles exact cutoff, skips fresh/answered/malformed orders and is idempotent', async () => {
  const db = new FakeFirestore();
  placed(db, 'expired', UNANSWERED_ORDER_MS);
  placed(db, 'fresh', UNANSWERED_ORDER_MS - 1);
  placed(db, 'accepted', UNANSWERED_ORDER_MS + 1, {status: 'accepted'});
  placed(db, 'malformed', UNANSWERED_ORDER_MS + 1, {statusHistory: []});
  const service = new AutoCancelService(db, () => NOW);
  assert.equal(await service.run(), 1);
  const cancelled = db.data.get('orders/expired');
  assert.equal(cancelled.status, 'cancelled');
  assert.deepEqual(cancelled.statusHistory.at(-1), {status: 'cancelled', at: Timestamp.fromDate(NOW), by: 'system'});
  assert.equal(await service.run(), 0);
  assert.equal(cancelled.statusHistory.length, 2);
  assert.equal(db.records('ledger').length, 0);
  assert.equal(db.data.get('orders/fresh').status, 'placed');
  assert.equal(db.data.get('orders/accepted').status, 'accepted');
});

test('acceptance racing an expiration produces exactly one final transition', async () => {
  for (const acceptanceFirst of [true, false]) {
    const {db} = setup();
    placed(db, 'race', UNANSWERED_ORDER_MS + 1);
    const orders = new OrderStatusService(db, () => NOW);
    const expiry = new AutoCancelService(db, () => NOW);
    const accept = () => orders.update('cook', {orderId: 'race', status: 'accepted', expectedStatus: 'placed'});
    await Promise.allSettled(acceptanceFirst ? [accept(), expiry.cancel('race')] : [expiry.cancel('race'), accept()]);
    const order = db.data.get('orders/race');
    assert.equal(order.status, acceptanceFirst ? 'accepted' : 'cancelled');
    assert.equal(order.statusHistory.length, 2);
  }
});

test('Cairo week uses local Monday boundaries and handles DST', () => {
  assert.equal(week.key, '2026-11-30');
  assert.equal(week.start.toISOString(), '2026-11-29T22:00:00.000Z');
  assert.equal(week.end.toISOString(), '2026-12-06T22:00:00.000Z');
  const summer = previousInsightWeek(new Date('2026-07-06T07:00:00Z'));
  assert.equal(summer.start.toISOString(), '2026-06-28T21:00:00.000Z');
  assert.equal(summer.end.toISOString(), '2026-07-05T21:00:00.000Z');
  const crossover = previousInsightWeek(new Date('2026-10-26T07:00:00Z'));
  assert.equal(crossover.end.toISOString(), '2026-10-25T21:00:00.000Z');
});

test('insights use only own prior-week orders and send only aggregated metrics to Gemini', async () => {
  const {db, prompts, service} = setup();
  assert.equal(await service.forVendor('cook', week), true);
  const insight = db.data.get('insights/cook_2026-11-30');
  assert.equal(insight.vendorId, 'cook');
  assert.equal(insight.weekOf.toDate().toISOString(), '2026-11-30T00:00:00.000Z');
  assert.deepEqual(insight.metrics, {orderCount: 3, completedOrders: 2, cancelledOrders: 1,
    unitsSold: 3, grossSales: 220, bestSellingDish: 'Koshari', bestSellingQuantity: 2,
    busiestDay: '2026-12-01', busiestDayOrders: 2,
    periodStart: '2026-11-29T22:00:00.000Z', periodEnd: '2026-12-06T22:00:00.000Z',
    dailyOrders: [
      {date: '2026-11-30', orders: 0}, {date: '2026-12-01', orders: 2},
      {date: '2026-12-02', orders: 0}, {date: '2026-12-03', orders: 0},
      {date: '2026-12-04', orders: 0}, {date: '2026-12-05', orders: 0}, {date: '2026-12-06', orders: 0},
    ], topDishes: [{dishId: 'dish', name: 'Koshari', quantity: 2}, {dishId: 'other', name: 'Mahshi', quantity: 1}],
    reportKind: 'weekly', generatedAt: NOW.toISOString()});
  assert.equal(JSON.stringify(prompts).includes('private-customer-id'), false);
  assert.equal(await service.forVendor('cook', week), false);
  assert.equal(prompts.length, 1);
});

test('free, expired, suspended and non-cook accounts never call Gemini', async () => {
  for (const changes of [db => db.seed('subscriptions/cook', {plan: 'free', status: 'simulated'}),
    db => db.seed('subscriptions/cook', {plan: 'premium', status: 'simulated', renewsAt: stamp('2026-12-01')}),
    db => db.seed('subscriptions/cook', {plan: 'premium', status: 'expired'}),
    db => db.seed('vendors/cook', {isVerified: false, verificationStatus: 'suspended'}),
    db => db.seed('users/cook', {role: 'customer'})]) {
    const {db, prompts, service} = setup(); changes(db);
    assert.equal(await service.forVendor('cook', week), false);
    assert.equal(prompts.length, 0);
    assert.equal(db.records('insights').length, 0);
  }
});

test('empty weeks have honest no-data text without inventing a best seller or calling Gemini', async () => {
  const {db, prompts, service} = setup();
  db.data = new Map([...db.data].filter(([key]) => !key.startsWith('orders/')));
  await service.forVendor('cook', week);
  const insight = db.data.get('insights/cook_2026-11-30');
  assert.match(insight.text, /No completed orders/);
  assert.equal(insight.metrics.bestSellingDish, null);
  assert.equal(insight.metrics.grossSales, 0);
  assert.equal(prompts.length, 0);
});

test('concurrent generation claims a single lease and never calls Gemini twice', async () => {
  const {db} = setup();
  let resolve, calls = 0;
  const wait = new Promise(r => {resolve = r;});
  const service = new WeeklyInsightService(db, async () => {calls++; await wait; return 'A useful insight.';}, () => NOW);
  const first = service.forVendor('cook', week);
  // Wait until the first request reaches Gemini and holds the lease.
  while (calls === 0) await new Promise(r => setImmediate(r));
  await assert.rejects(service.forVendor('cook', week), /already in progress/);
  resolve();
  assert.equal(await first, true);
  assert.equal(calls, 1);
});

test('generation errors leave no fabricated insight and can be retried', async () => {
  const {db, service} = setup();
  const failing = new WeeklyInsightService(db, async () => {throw new Error('AI unavailable');}, () => NOW);
  await assert.rejects(failing.forVendor('cook', week), /AI unavailable/);
  assert.equal(db.records('insights').length, 0);
  assert.equal(await service.forVendor('cook', week), true);
});

test('downgrading during generation prevents the final insight write', async () => {
  const {db} = setup();
  const service = new WeeklyInsightService(db, async () => {
    db.seed('subscriptions/cook', {plan: 'free', status: 'simulated'}); return 'Do not publish.';
  }, () => NOW);
  assert.equal(await service.forVendor('cook', week), false);
  assert.equal(db.records('insights').length, 0);
});

test('scheduled runs are idempotent and checkpoint pages without skipping later Premium cooks', async () => {
  const {db, prompts, service} = setup();
  for (let i = 0; i < 72; i++) {
    const id = `vendor${i.toString().padStart(2, '0')}`;
    db.seed(`users/${id}`, {role: 'cook'});
    db.seed(`vendors/${id}`, {isVerified: true, verificationStatus: 'verified'});
    db.seed(`subscriptions/${id}`, {plan: 'premium', status: 'simulated', renewsAt: null});
  }
  await service.run(NOW);
  assert.equal(db.records('insights').length, 10);
  // More than the scheduler's finite retry budget is completed by durable continuation.
  const delayed = new WeeklyInsightService(db, async () => {throw new Error('Empty vendors need no model');},
    () => new Date('2026-12-21T07:00:00Z'));
  for (let i = 0; i < 7; i++) await delayed.resumePending();
  assert.equal(db.records('insights').length, 73);
  assert.ok(db.records('insights').every(([key]) => key.endsWith('_2026-11-30')));
  assert.equal(await service.run(NOW), 0);
  assert.equal(await service.resumePending(), 0);
  assert.equal(prompts.length, 1);
});

test('a failing cohort cannot consume all continuation slots before later cooks are scanned', async () => {
  const {db} = setup();
  for (let i = 0; i < 15; i++) {
    const id = `a${i.toString().padStart(2, '0')}`;
    db.seed(`users/${id}`, {role: 'cook', language: i < 10 ? 'ar' : 'en'});
    db.seed(`vendors/${id}`, {isVerified: true, verificationStatus: 'verified'});
    db.seed(`subscriptions/${id}`, {plan: 'premium', status: 'simulated', renewsAt: null});
    db.seed(`orders/${id}`, {vendorId: id, createdAt: stamp('2026-12-01T10:00:00Z'), status: 'delivered', subtotal: 100, items: []});
  }
  const service = new WeeklyInsightService(db, async (_metrics, language) => {
    if (language === 'ar') throw new Error('Temporary language-specific failure');
    return 'A useful insight.';
  }, () => NOW);
  await service.run(NOW); // first ten fail
  await service.resumePending(); // five retries and five fresh cooks
  assert.equal(db.records('insights').length, 5);
  assert.ok(db.data.has('insights/a14_2026-11-30'));
  assert.equal(db.data.get('weeklyInsightRuns/2026-11-30').complete, false);
});

test('metrics reject invalid item quantities and use deterministic ties', () => {
  const at = stamp('2026-12-01T10:00:00Z');
  const metrics = insightMetrics([{createdAt: at, status: 'delivered', subtotal: NaN,
    items: [{dishId: 'b', name: 'B', quantity: 1}, {dishId: 'a', name: 'A', quantity: 1},
      {dishId: 'bad', name: 'Bad', quantity: -2}]}], week);
  assert.equal(metrics.bestSellingDish, 'A');
  assert.equal(metrics.unitsSold, 2);
  assert.equal(metrics.grossSales, 0);
});
