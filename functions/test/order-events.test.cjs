const {test} = require('node:test');
const assert = require('node:assert/strict');
const {createHash} = require('node:crypto');
const {Timestamp} = require('firebase-admin/firestore');
const {OrderEventService} = require('../lib/orders/events');
const {FakeFirestore} = require('./fake-firestore.cjs');

const NOW = new Date('2026-12-06T12:00:00Z');
const AT = Timestamp.fromDate(NOW);
function order(status = 'placed', extra = {}) {
  return {id: 'o1', customerId: 'customer', vendorId: 'cook', subtotal: 100.25,
    commission: 10.03, total: 105.25, promoCode: 'SAVE10', paymentMethod: 'cash',
    deliveryType: 'delivery', status,
    statusHistory: [{status: 'placed', at: AT}, ...(status === 'placed' ? [] : [{status, at: AT}])],
    ...extra};
}
function setup(send) {
  const db = new FakeFirestore();
  db.seed('users/customer', {language: 'en', fcmTokens: ['customer-token']});
  db.seed('users/cook', {language: 'ar', fcmTokens: ['cook-token']});
  const calls = [];
  const messaging = {sendEachForMulticast: async message => {
    calls.push(message);
    return send ? send(message, calls.length) : {
      responses: message.tokens.map(() => ({success: true})),
    };
  }};
  return {db, calls, service: new OrderEventService(db, messaging, () => NOW)};
}

test('new order notifies only the cook in their language with a typed Android payload', async () => {
  const {db, calls, service} = setup();
  const snapshot = order();
  await service.created('create-1', 'o1', snapshot);
  assert.equal(calls.length, 1);
  assert.deepEqual(calls[0].tokens, ['cook-token']);
  assert.equal(calls[0].notification.title, 'طلب جديد');
  assert.deepEqual(calls[0].data, {type: 'order_created', eventId: 'create-1', recipientId: 'cook',
    orderId: 'o1', status: 'placed', occurredAt: NOW.toISOString()});
  assert.equal(calls[0].android.notification.channelId, 'tabkha_orders');
  assert.equal(db.records('ledger').length, 0);
  assert.deepEqual(snapshot, order());
});

test('every actual status change notifies the customer; no-op updates and non-placed creations do not', async () => {
  const {calls, service} = setup();
  for (const status of ['accepted', 'preparing', 'ready', 'out_for_delivery', 'picked_up',
    'delivered', 'rated', 'cancelled', 'rejected']) {
    await service.changed(status, 'o1', order(), order(status));
    assert.deepEqual(calls.at(-1).tokens, ['customer-token']);
    assert.equal(calls.at(-1).data.status, status);
    assert.equal(calls.at(-1).notification.title, 'Order update');
  }
  assert.equal(calls.length, 9);
  await service.changed('no-op', 'o1', order('accepted'), {...order('accepted'), total: 1});
  await service.created('seed-delivered', 'o1', order('delivered'));
  assert.equal(calls.length, 9);
});

test('replayed events do not resend notifications', async () => {
  const {calls, service} = setup();
  await service.created('e1', 'o1', order());
  await service.created('e1', 'o1', order());
  assert.equal(calls.length, 1);
});

test('concurrent invocations claim one event; retry after completion sends nothing', async () => {
  let release;
  const gate = new Promise(resolve => { release = resolve; });
  let started;
  const ready = new Promise(resolve => { started = resolve; });
  const {service, calls} = setup(async message => {
    started(); await gate;
    return {responses: message.tokens.map(() => ({success: true}))};
  });
  const first = service.created('same', 'o1', order());
  await ready;
  await assert.rejects(service.created('same', 'o1', order()), /already being processed/);
  release(); await first;
  await service.created('same', 'o1', order());
  assert.equal(calls.length, 1);
});

test('a crashed invocation can be reclaimed after its lease expires', async () => {
  const {db, service, calls} = setup();
  const id = createHash('sha256').update('order_created:e1').digest('hex');
  db.seed(`orderNotificationEvents/${id}`, {state: 'sending',
    leaseUntilMs: NOW.getTime() - 1, completedTokens: []});
  await service.created('e1', 'o1', order());
  assert.equal(calls.length, 1);
  assert.equal(db.data.get(`orderNotificationEvents/${id}`).state, 'complete');
});

test('transient failures retry only failed devices, preserving successful sends', async () => {
  const {db, service, calls} = setup((message, attempt) => ({responses: message.tokens.map(token =>
    token === 'retry' && attempt === 1 ? {success: false, error: {code: 'messaging/server-unavailable'}} : {success: true})}));
  db.seed('users/customer', {fcmTokens: ['good', 'retry']});
  await assert.rejects(service.changed('e1', 'o1', order(), order('accepted')), /Transient FCM/);
  await service.changed('e1', 'o1', order(), order('accepted'));
  assert.deepEqual(calls.map(c => c.tokens), [['good', 'retry'], ['retry']]);
});

test('pruning dead tokens preserves a device registered while the push was sending', async () => {
  const {db, service, calls} = setup(() => {
    db.seed('users/customer', {fcmTokens: ['dead', 'good', 'new-device']});
    return {responses: [{success: false, error: {code: 'messaging/registration-token-not-registered'}}, {success: true}]};
  });
  db.seed('users/customer', {fcmTokens: ['dead', 'good']});
  await service.changed('e1', 'o1', order(), order('accepted'));
  assert.deepEqual(db.data.get('users/customer').fcmTokens, ['good', 'new-device']);
  await service.changed('e1', 'o1', order(), order('accepted'));
  assert.equal(calls.length, 1);
});

test('transport failure releases the claim and leaves delivery revenue recorded', async () => {
  const {db, service} = setup(() => { throw new Error('offline'); });
  await assert.rejects(service.changed('e1', 'o1', order('ready'), order('delivered')), /offline/);
  assert.equal(db.data.get('ledger/o1').net, 90.22);
  assert.equal(db.records('orderNotificationEvents')[0][1].state, 'retry');
});

test('missing user, missing tokens and duplicate tokens are handled without blocking the trigger', async () => {
  const {db, service, calls} = setup();
  db.data.delete('users/cook');
  await service.created('missing', 'o1', order());
  db.seed('users/cook', {});
  await service.created('empty', 'o1', order());
  assert.equal(calls.length, 0);
  db.seed('users/cook', {fcmTokens: ['a', 'a', '', null]});
  await service.created('duplicates', 'o1', order());
  assert.deepEqual(calls[0].tokens, ['a']);
});

test('delivery ledger is immutable under concurrent/replayed events and independent of fees, promos and payment method', async () => {
  const {db, service} = setup();
  const delivered = order('delivered', {paymentMethod: 'card', total: 55.12, deliveryType: 'pickup'});
  await Promise.all(Array.from({length: 5}, (_, i) => service.changed(`delivered-${i}`, 'o1', order('ready'), delivered)));
  assert.deepEqual(db.data.get('ledger/o1'), {orderId: 'o1', vendorId: 'cook', gross: 100.25,
    commission: 10.03, net: 90.22, createdAt: AT});
  await service.recordDelivery('o1', {...delivered, subtotal: 999});
  assert.equal(db.data.get('ledger/o1').gross, 100.25);
});

test('out-of-order processing does not lose delivery revenue or regress order data', async () => {
  const {db, calls, service} = setup();
  db.seed('orders/o1', order('delivered'));
  await service.changed('delivered', 'o1', order('out_for_delivery'), order('delivered'));
  await service.changed('accepted', 'o1', order(), order('accepted'));
  assert.equal(db.records('ledger').length, 1);
  assert.equal(db.data.get('orders/o1').status, 'delivered');
  assert.deepEqual(calls.map(c => c.data.status), ['delivered', 'accepted']);
});

test('malformed notifications and invalid ledger amounts fail closed', async () => {
  const {db, calls, service} = setup();
  await service.created('bad', 'o1', order('placed', {vendorId: '../foreign'}));
  await service.changed('bad-history', 'o1', order(), order('accepted', {statusHistory: []}));
  for (const subtotal of [NaN, Infinity, -1, '100']) {
    await service.recordDelivery('bad', order('delivered', {subtotal}));
  }
  assert.equal(calls.length, 0);
  assert.equal(db.records('ledger').length, 0);
});

test('FCM multicast batches do not exceed 500 devices', async () => {
  const {db, calls, service} = setup();
  db.seed('users/cook', {fcmTokens: Array.from({length: 501}, (_, i) => `t${i}`)});
  await service.created('many', 'o1', order());
  assert.deepEqual(calls.map(c => c.tokens.length), [500, 1]);
});
