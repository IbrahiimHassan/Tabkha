const {test} = require('node:test');
const assert = require('node:assert/strict');
const {CheckoutService} = require('../lib/checkout/service');
const {parseCheckout, cairoTime} = require('../lib/checkout/domain');
const {FakeFirestore} = require('./fake-firestore.cjs');

const NOW = new Date('2026-12-02T10:00:00Z');
const input = {vendorId: 'cook_1', items: [{dishId: 'dish_1', quantity: 1}, {dishId: 'dish_2', quantity: 2}],
  deliveryMethod: 'delivery', address: {street: '10 Example Street, Cairo', details: 'Floor 2'}, promoCode: 'welcome10'};
const config = {publicKey: 'egy_pk_test_fixture', secretKey: 'egy_sk_test_fixture', integrationId: 123,
  webhookUrl: 'https://example.invalid/paymobWebhook'};
const gateway = async () => ({clientSecret: 'test-client-secret', intentionId: 'pi_test_fixture', orderId: 1001});

function setup() {
  const db = new FakeFirestore();
  db.seed('users/sara', {role: 'customer', name: 'Sara Ali', phone: '+201000000000'});
  db.seed('users/omar', {role: 'customer'});
  db.seed('users/cook_1', {role: 'cook'});
  db.seed('vendors/cook_1', {isVerified: true, verificationStatus: 'verified', kitchenName: 'Om Ahmed', dailyCapacity: 10, cutoffTime: '18:00'});
  db.seed('dishes/dish_1', {vendorId: 'cook_1', vendorVerified: true, isAvailable: true, titleEn: 'Zucchini', price: 95});
  db.seed('dishes/dish_2', {vendorId: 'cook_1', vendorVerified: true, isAvailable: true, titleEn: 'Rice pudding', price: 80});
  db.seed('promoCodes/WELCOME10', {active: true, percent: 10, usedCount: 0, maxUses: 10});
  return {db, service: new CheckoutService(db, () => NOW)};
}

function callback(changes = {}) {
  return {id: 201, order: {id: 1001}, integration_id: 123, amount_cents: 24450, currency: 'EGP',
    success: true, pending: false, error_occured: false, is_auth: false, is_standalone_payment: true,
    is_refunded: false, is_voided: false, is_live: false, source_data: {type: 'card'}, ...changes};
}

test('server quote uses canonical prices, quantities, discount and delivery fee', async () => {
  const {service} = setup();
  const quote = await service.quote('sara', {...input, amount: 1,
    items: input.items.map((item) => ({...item, price: .01}))});
  assert.equal(quote.subtotalCents, 25500);
  assert.equal(quote.discountCents, 2550);
  assert.equal(quote.totalCents, 24450);
  assert.equal(quote.commissionCents, 2550);
  assert.equal(quote.input.promoCode, 'WELCOME10');
  assert.equal((await service.quote('sara', {...input, deliveryMethod: 'pickup'})).totalCents, 22950);
});

test('input rejects path injection, mixed duplicate items and invalid quantities', () => {
  for (const bad of [{...input, vendorId: '../users'}, {...input, items: [{dishId: 'dish_1', quantity: -1}]},
    {...input, items: [input.items[0], input.items[0]]}, {...input, address: {street: ''}},
    {...input, scheduledFor: '2026-01-01'}]) {
    assert.throws(() => parseCheckout(bad, NOW), {code: 'invalid-argument'});
  }
});

test('cook role, unverified kitchens, unavailable dishes and exhausted promos are rejected', async () => {
  const {db, service} = setup();
  await assert.rejects(service.quote('cook_1', input), {code: 'permission-denied'});
  db.seed('dishes/dish_1', {vendorId: 'another_cook', vendorVerified: true, isAvailable: true, price: 95});
  await assert.rejects(service.quote('sara', input), {code: 'failed-precondition'});
  db.seed('vendors/cook_1', {isVerified: false});
  await assert.rejects(service.quote('sara', input), {code: 'failed-precondition'});
  const fresh = setup();
  fresh.db.seed('promoCodes/WELCOME10', {active: true, percent: 10, usedCount: 10, maxUses: 10});
  await assert.rejects(fresh.service.quote('sara', input), {code: 'failed-precondition'});
});

test('Cairo cutoff and daily capacity are enforced with Egypt DST', async () => {
  assert.equal(cairoTime(new Date('2026-07-01T10:00:00Z')).minute, 13 * 60);
  assert.equal(cairoTime(NOW).minute, 12 * 60);
  const {db, service} = setup();
  db.seed('checkoutCapacity/cook_1_2026-12-02', {bookedUnits: 8});
  await assert.rejects(service.quote('sara', input), {code: 'resource-exhausted'});
  const late = new CheckoutService(db, () => new Date('2026-12-02T16:00:00Z'));
  await assert.rejects(late.quote('sara', input), {code: 'failed-precondition'});
});

test('cash retry is idempotent and promo/capacity update once in an atomic commit', async () => {
  const {db, service} = setup();
  const quote = await service.quote('sara', input);
  const [a, b] = await Promise.all([service.cash('sara', {quoteId: quote.quoteId}), service.cash('sara', {quoteId: quote.quoteId})]);
  assert.equal(a.orderId, b.orderId);
  assert.equal(db.records('orders').length, 1);
  assert.equal(db.data.get('promoCodes/WELCOME10').usedCount, 1);
  assert.equal(db.data.get('checkoutCapacity/cook_1_2026-12-02').bookedUnits, 3);
  const order = db.data.get(`orders/${a.orderId}`);
  assert.equal(order.total, 244.5);
  assert.equal(order.statusHistory[0].status, 'placed');
  assert.equal(db.data.get(`checkoutDetails/${a.orderId}`).draft.address.street, input.address.street);
});

test('other customers cannot read, pay or create an order from a quote', async () => {
  const {service} = setup();
  const quote = await service.quote('sara', input);
  await assert.rejects(service.cash('omar', {quoteId: quote.quoteId}), {code: 'not-found'});
  await assert.rejects(service.status('omar', {quoteId: quote.quoteId}), {code: 'not-found'});
  await assert.rejects(service.intention('omar', 'omar@example.test', {quoteId: quote.quoteId}, config, gateway), {code: 'not-found'});
});

test('changed prices prevent cash creation without incrementing promo use', async () => {
  const {db, service} = setup();
  const quote = await service.quote('sara', input);
  db.seed('dishes/dish_1', {...db.data.get('dishes/dish_1'), price: 100});
  await assert.rejects(service.cash('sara', {quoteId: quote.quoteId}), {code: 'failed-precondition'});
  assert.equal(db.records('orders').length, 0);
  assert.equal(db.data.get('promoCodes/WELCOME10').usedCount, 0);
});

test('intention retry returns the same client secret; no order exists before verified callback', async () => {
  const {db, service} = setup();
  const quote = await service.quote('sara', input);
  let calls = 0;
  const create = async (...args) => { calls++; return gateway(...args); };
  const a = await service.intention('sara', 'sara@example.test', {quoteId: quote.quoteId}, config, create);
  const b = await service.intention('sara', 'sara@example.test', {quoteId: quote.quoteId}, config, create);
  assert.equal(calls, 1);
  assert.equal(a.clientSecret, b.clientSecret);
  assert.equal(db.records('orders').length, 0);
  await assert.rejects(service.cash('sara', {quoteId: quote.quoteId}), {code: 'failed-precondition'});
  await service.callback(callback());
  await service.callback(callback());
  assert.equal(db.records('orders').length, 1);
  assert.equal(db.data.get('promoCodes/WELCOME10').usedCount, 1);
  assert.equal(db.data.get(`orders/${quote.quoteId}`).paymentMethod, 'card');
  assert.equal((await service.status('sara', {quoteId: quote.quoteId})).paymentStatus, 'approved');
});

test('pending callback can become approved and mismatched amounts cannot create orders', async () => {
  const {db, service} = setup();
  const quote = await service.quote('sara', input);
  await service.intention('sara', 'sara@example.test', {quoteId: quote.quoteId}, config, gateway);
  await assert.rejects(service.callback(callback({amount_cents: 1})), {code: 'permission-denied'});
  await service.callback(callback({pending: true}));
  assert.equal(db.records('paymentEvents').length, 0);
  await service.callback(callback());
  assert.equal(db.records('orders').length, 1);
});

test('decline keeps the checkout unpaid; confirmed payment with lost availability is retained for review', async () => {
  const {db, service} = setup();
  const quote = await service.quote('sara', input);
  await service.intention('sara', 'sara@example.test', {quoteId: quote.quoteId}, config, gateway);
  await service.callback(callback({success: false}));
  assert.equal(db.records('orders').length, 0);
  assert.equal((await service.status('sara', {quoteId: quote.quoteId})).paymentStatus, 'declined');
  const fresh = setup();
  const other = await fresh.service.quote('sara', input);
  await fresh.service.intention('sara', 'sara@example.test', {quoteId: other.quoteId}, config, gateway);
  fresh.db.seed('checkoutCapacity/cook_1_2026-12-02', {bookedUnits: 10});
  await fresh.service.callback(callback());
  assert.equal(fresh.db.records('orders').length, 0);
  assert.equal((await fresh.service.status('sara', {quoteId: other.quoteId})).paymentStatus, 'requires_review');
  await assert.rejects(fresh.service.cash('sara', {quoteId: other.quoteId}), {code: 'failed-precondition'});
});
