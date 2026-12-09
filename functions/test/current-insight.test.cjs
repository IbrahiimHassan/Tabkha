const {test} = require('node:test');
const assert = require('node:assert/strict');
const {Timestamp} = require('firebase-admin/firestore');
const {CurrentInsightService, currentInsightWindow} = require('../lib/insights/current');
const {WeeklyInsightService, previousInsightWeek} = require('../lib/insights/service');
const {FakeFirestore} = require('./fake-firestore.cjs');

const NOW = new Date('2026-12-09T12:00:00Z');
const timestamp = (date) => Timestamp.fromDate(new Date(date));

function setup() {
  const db = new FakeFirestore();
  db.seed('users/cook', {role: 'cook', language: 'en'});
  db.seed('vendors/cook', {isVerified: true, verificationStatus: 'verified'});
  db.seed('subscriptions/cook', {vendorId: 'cook', plan: 'premium', status: 'simulated', renewsAt: null});
  const order = (date, overrides = {}) => ({vendorId: 'cook', customerId: 'private-customer',
    address: 'private-address', createdAt: timestamp(date), status: 'delivered', subtotal: 100,
    items: [{dishId: 'mahshi', name: 'Mahshi', quantity: 2}], ...overrides});
  db.seed('orders/today', order('2026-12-09T09:00:00Z'));
  db.seed('orders/yesterday', order('2026-12-08T10:00:00Z', {subtotal: 80, status: 'rated',
    items: [{dishId: 'soup', name: 'Lentil soup', quantity: 1}]}));
  db.seed('orders/cancelled', order('2026-12-07T12:00:00Z', {status: 'cancelled'}));
  db.seed('orders/future', order('2026-12-10T10:00:00Z'));
  db.seed('orders/foreign', order('2026-12-09T10:00:00Z', {vendorId: 'other', subtotal: 999999}));
  db.seed('orders/old', order('2026-12-01T10:00:00Z'));
  const prompts = [];
  let clock = NOW;
  const generate = async (metrics, language) => {prompts.push({metrics, language}); return 'Mahshi sold best. Wednesday was busiest.';};
  return {db, prompts, generate, order, service: new CurrentInsightService(db, generate, () => clock),
    setNow: value => {clock = value;}};
}

test('instant callable rejects unauthenticated requests', async () => {
  const {requestWeeklyInsight} = require('../lib/index');
  await assert.rejects(requestWeeklyInsight.run({data: {vendorId: 'cook'}}), {code: 'unauthenticated'});
});

test('current window includes today and the preceding six Cairo dates, including DST', () => {
  const period = currentInsightWindow(NOW);
  assert.equal(period.start.toISOString(), '2026-12-02T22:00:00.000Z');
  assert.equal(period.end.toISOString(), '2026-12-09T12:00:00.001Z');
  const midnight = currentInsightWindow(new Date('2026-07-05T22:00:00Z')); // Monday 01:00 Cairo
  assert.equal(midnight.start.toISOString(), '2026-06-29T21:00:00.000Z');
  const springForward = currentInsightWindow(new Date('2026-04-30T10:00:00Z'));
  assert.equal(springForward.start.toISOString(), '2026-04-23T22:00:00.000Z');
});

test('first subscription report includes this week and only the cook own recent orders', async () => {
  const {db, prompts, service} = setup();
  const result = await service.request('cook', {vendorId: 'cook'});
  assert.deepEqual(result, {status: 'ready', insightId: 'cook_current', generated: true});
  const report = db.data.get('insights/cook_current');
  assert.deepEqual(Object.keys(report).sort(), ['metrics', 'text', 'vendorId', 'weekOf']);
  assert.equal(report.metrics.reportKind, 'instant');
  assert.equal(report.metrics.generatedAt, NOW.toISOString());
  assert.equal(report.metrics.orderCount, 3);
  assert.equal(report.metrics.completedOrders, 2);
  assert.equal(report.metrics.cancelledOrders, 1);
  assert.equal(report.metrics.grossSales, 180);
  assert.equal(report.metrics.bestSellingDish, 'Mahshi');
  assert.equal(report.metrics.dailyOrders.length, 7);
  assert.deepEqual(report.metrics.dailyOrders.at(-1), {date: '2026-12-09', orders: 1});
  assert.deepEqual(report.metrics.topDishes, [{dishId: 'mahshi', name: 'Mahshi', quantity: 2},
    {dishId: 'soup', name: 'Lentil soup', quantity: 1}]);
  assert.equal(JSON.stringify(prompts).includes('private-'), false);
  assert.equal(prompts.length, 1);
});

test('ready reports are cached, but a new delivery changes the fingerprint immediately', async () => {
  const {db, prompts, order, service} = setup();
  await service.request('cook', {});
  assert.deepEqual(await service.request('cook', {}), {status: 'ready', insightId: 'cook_current', generated: false});
  assert.equal(prompts.length, 1);
  db.seed('orders/new-delivery', order('2026-12-09T11:30:00Z'));
  assert.equal((await service.request('cook', {})).generated, true);
  assert.equal(prompts.length, 2);
  assert.equal(db.data.get('insights/cook_current').metrics.completedOrders, 3);
  assert.equal(db.records('insights').length, 1);
});

test('new cooks receive an immediate honest empty report and later sales replace it', async () => {
  const {db, prompts, order, service} = setup();
  db.data = new Map([...db.data].filter(([path]) => !path.startsWith('orders/')));
  await service.request('cook', {});
  const empty = db.data.get('insights/cook_current');
  assert.match(empty.text, /No completed orders in the last seven days/);
  assert.equal(empty.metrics.bestSellingDish, null);
  assert.ok(empty.metrics.dailyOrders.every(day => day.orders === 0));
  assert.equal(prompts.length, 0);
  db.seed('orders/first-delivery', order('2026-12-09T11:00:00Z'));
  await service.request('cook', {});
  assert.equal(prompts.length, 1);
  assert.equal(db.data.get('insights/cook_current').metrics.bestSellingDish, 'Mahshi');
});

test('account spoofing, free, expired, suspended and noncook requests never generate', async () => {
  const first = setup();
  await assert.rejects(first.service.request('cook', {vendorId: 'other'}), {code: 'permission-denied'});
  for (const change of [
    db => db.seed('subscriptions/cook', {plan: 'free', status: 'simulated'}),
    db => db.seed('subscriptions/cook', {plan: 'premium', status: 'active', renewsAt: timestamp(NOW)}),
    db => db.seed('vendors/cook', {isVerified: false, verificationStatus: 'suspended'}),
    db => db.seed('users/cook', {role: 'customer'}),
  ]) {
    const {db, prompts, service} = setup();
    change(db);
    await assert.rejects(service.request('cook', {}), {code: 'permission-denied'});
    assert.equal(prompts.length, 0);
    assert.equal(db.records('insights').length, 0);
    assert.equal(db.records('insightGenerationJobs').length, 0);
  }
});

test('concurrent instant requests return generation state and share one model call', async () => {
  const {db} = setup();
  let calls = 0, resolve;
  const gate = new Promise(r => {resolve = r;});
  const service = new CurrentInsightService(db, async () => {calls++; await gate; return 'A useful insight.';}, () => NOW);
  const first = service.request('cook', {});
  while (calls === 0) await new Promise(r => setImmediate(r));
  assert.deepEqual(await service.request('cook', {}),
    {status: 'generating', insightId: 'cook_current', generated: false, retryAfterSeconds: 3});
  resolve();
  assert.equal((await first).status, 'ready');
  assert.equal((await service.request('cook', {})).generated, false);
  assert.equal(calls, 1);
});

test('failed model generation releases the lease, preserves an old report and can be retried', async () => {
  const {db, service} = setup();
  db.seed('insights/cook_current', {vendorId: 'cook', text: 'Previously generated report.',
    weekOf: timestamp('2026-12-08'), metrics: {reportKind: 'instant'}});
  const failing = new CurrentInsightService(db, async () => {throw new Error('Gemini unavailable');}, () => NOW);
  await assert.rejects(failing.request('cook', {}), /Gemini unavailable/);
  assert.equal(db.data.get('insightGenerationJobs/cook_current').leaseUntilMs, 0);
  assert.equal(db.data.get('insights/cook_current').text, 'Previously generated report.');
  assert.equal((await service.request('cook', {})).generated, true);
});

test('stale crash leases recover and valid unchanged reports refresh after six hours', async () => {
  const {db, prompts, service, setNow} = setup();
  db.seed('insightGenerationJobs/cook_current', {attemptId: 'crashed', leaseUntilMs: NOW.getTime() - 1});
  await service.request('cook', {});
  setNow(new Date(NOW.getTime() + 6 * 60 * 60 * 1000));
  assert.equal((await service.request('cook', {})).generated, true);
  assert.equal(prompts.length, 2);
});

test('downgrading or suspension during generation prevents instant publication', async () => {
  for (const change of [db => db.seed('subscriptions/cook', {plan: 'free', status: 'simulated'}),
    db => db.seed('vendors/cook', {isVerified: false, verificationStatus: 'suspended'})]) {
    const {db} = setup();
    const service = new CurrentInsightService(db, async () => {change(db); return 'Do not publish.';}, () => NOW);
    await assert.rejects(service.request('cook', {}), {code: 'permission-denied'});
    assert.equal(db.records('insights').length, 0);
    assert.equal(db.data.get('insightGenerationJobs/cook_current').leaseUntilMs, 0);
  }
});

test('instant reports coexist with immutable Monday weekly history', async () => {
  const {db, generate, service} = setup();
  await service.request('cook', {});
  const weekly = new WeeklyInsightService(db, generate, () => NOW);
  await weekly.forVendor('cook', previousInsightWeek(NOW));
  assert.equal(db.records('insights').length, 2);
  assert.equal(db.data.get('insights/cook_2026-11-30').metrics.reportKind, 'weekly');
  assert.equal(db.data.get('insights/cook_current').metrics.reportKind, 'instant');
  assert.equal(await weekly.forVendor('cook', previousInsightWeek(NOW)), false);
});
