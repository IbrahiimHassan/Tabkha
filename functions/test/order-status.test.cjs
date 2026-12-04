const {test} = require('node:test');
const assert = require('node:assert/strict');
const {Timestamp} = require('firebase-admin/firestore');
const {OrderStatusService} = require('../lib/orders/service');
const {FakeFirestore} = require('./fake-firestore.cjs');

const NOW = new Date('2026-12-04T10:00:00Z');
const INITIAL = Timestamp.fromDate(new Date('2026-12-04T09:00:00Z'));
const request = (status = 'accepted', expectedStatus = 'placed') => ({orderId: 'order_1', status, expectedStatus});

function setup(overrides = {}) {
  const db = new FakeFirestore();
  db.seed('users/customer', {role: 'customer'});
  db.seed('users/other', {role: 'customer'});
  db.seed('users/cook', {role: 'cook'});
  db.seed('users/cook2', {role: 'cook'});
  db.seed('users/admin', {role: 'admin', isAdmin: true});
  db.seed('vendors/cook', {isVerified: true, verificationStatus: 'verified'});
  db.seed('vendors/cook2', {isVerified: true, verificationStatus: 'verified'});
  db.seed('orders/order_1', {
    id: 'order_1', customerId: 'customer', vendorId: 'cook', deliveryType: 'delivery',
    paymentMethod: 'cash', items: [{dishId: 'dish', name: 'Dish', quantity: 1, price: 100}],
    subtotal: 100, total: 115, commission: 10, createdAt: INITIAL, updatedAt: INITIAL,
    status: 'placed', statusHistory: [{status: 'placed', at: INITIAL, by: 'customer'}], ...overrides,
  });
  return {db, service: new OrderStatusService(db, () => NOW)};
}

test('callable rejects unauthenticated requests before accessing Firestore', async () => {
  const {updateOrderStatus} = require('../lib/index');
  await assert.rejects(updateOrderStatus.run({data: request()}), {code: 'unauthenticated'});
});

test('valid action updates only status, history and timestamp with the authenticated actor', async () => {
  const {db, service} = setup();
  const before = db.data.get('orders/order_1');
  const result = await service.update('cook', {...request(), by: 'admin', at: '1999-01-01', total: 0});
  const after = db.data.get('orders/order_1');
  const at = Timestamp.fromDate(NOW);
  assert.deepEqual(result, {orderId: 'order_1', status: 'accepted', changed: true});
  assert.deepEqual(after, {...before, status: 'accepted', updatedAt: at,
    statusHistory: [...before.statusHistory, {status: 'accepted', at, by: 'cook'}]});
});

test('all status pairs obey the state machine for both delivery types', async () => {
  const statuses = ['placed', 'accepted', 'preparing', 'ready', 'out_for_delivery',
    'picked_up', 'delivered', 'rated', 'rejected', 'cancelled'];
  for (const deliveryType of ['delivery', 'pickup']) {
    const edges = new Set(['placed:accepted', 'placed:rejected', 'placed:cancelled',
      'accepted:preparing', 'preparing:ready', ...(deliveryType === 'delivery'
        ? ['ready:out_for_delivery', 'out_for_delivery:delivered']
        : ['ready:picked_up', 'picked_up:delivered'])]);
    for (const from of statuses) {
      for (const to of statuses) {
        const {db, service} = setup({deliveryType, status: from,
          statusHistory: [{status: from, at: INITIAL, by: 'cook'}]});
        const before = db.data.get('orders/order_1');
        const action = service.update(to === 'cancelled' ? 'customer' : 'cook', request(to, from));
        if (edges.has(`${from}:${to}`)) {
          await action;
          assert.equal(db.data.get('orders/order_1').status, to);
        } else {
          await assert.rejects(action, (error) => ['failed-precondition', 'permission-denied'].includes(error.code),
            `${deliveryType}: ${from} -> ${to}`);
          assert.deepEqual(db.data.get('orders/order_1'), before);
        }
      }
    }
  }
});

test('customers may only cancel their own placed orders', async () => {
  const {db, service} = setup();
  await assert.rejects(service.update('customer', request()), {code: 'permission-denied'});
  await assert.rejects(service.update('other', request('cancelled')), {code: 'permission-denied'});
  await assert.rejects(service.update('cook', request('cancelled')), {code: 'permission-denied'});
  await service.update('customer', request('cancelled'));
  assert.equal(db.data.get('orders/order_1').statusHistory.at(-1).by, 'customer');
});

test('unrelated cooks, admins, missing profiles and forged roles have no override', async () => {
  const {db, service} = setup();
  const before = db.data.get('orders/order_1');
  for (const uid of ['cook2', 'admin', 'missing']) {
    await assert.rejects(service.update(uid, request()), {code: 'permission-denied'});
  }
  db.seed('users/cook', {role: 'customer'});
  await assert.rejects(service.update('cook', {...request(), role: 'cook', isVerified: true}), {code: 'permission-denied'});
  assert.deepEqual(db.data.get('orders/order_1'), before);
});

test('verification status and flag must both authorize the cook', async () => {
  for (const vendor of [undefined, {isVerified: false, verificationStatus: 'verified'},
    ...['pending', 'rejected', 'suspended'].map(verificationStatus => ({isVerified: true, verificationStatus}))]) {
    const {db, service} = setup();
    if (vendor) db.seed('vendors/cook', vendor);
    else db.data.delete('vendors/cook');
    await assert.rejects(service.update('cook', request()), {code: 'permission-denied'});
    assert.equal(db.data.get('orders/order_1').statusHistory.length, 1);
  }
});

test('input validation rejects missing status, unknown values and document path injection', async () => {
  const {service} = setup();
  for (const value of [null, [], {}, {...request(), orderId: '../users/cook'},
    {...request(), orderId: ''}, {...request(), status: 'outForDelivery'},
    {...request(), status: 1}, {...request(), expectedStatus: undefined},
    {...request(), expectedStatus: 'unknown'}]) {
    await assert.rejects(service.update('cook', value), {code: 'invalid-argument'});
  }
  await assert.rejects(service.update('cook', {...request(), orderId: 'missing'}), {code: 'not-found'});
});

test('duplicate successful actions do not append history or change timestamps', async () => {
  const {db, service} = setup();
  await service.update('cook', request());
  const before = db.data.get('orders/order_1');
  const retry = await service.update('cook', request());
  assert.equal(retry.changed, false);
  assert.deepEqual(db.data.get('orders/order_1'), before);
  await service.update('cook', request('preparing', 'accepted'));
  await assert.rejects(service.update('cook', request()), {code: 'failed-precondition'});
  assert.equal(db.data.get('orders/order_1').statusHistory.length, 3);
});

test('an already reached target is not a retry with a different expected state or actor', async () => {
  const {db, service} = setup();
  await service.update('cook', request());
  await assert.rejects(service.update('cook', request('accepted', 'preparing')), {code: 'failed-precondition'});
  db.data.get('orders/order_1').statusHistory.at(-1).by = 'someone_else';
  await assert.rejects(service.update('cook', request()), {code: 'failed-precondition'});
});

test('stale actions and corrupt history fail without modifying the order', async () => {
  for (const overrides of [{statusHistory: []}, {statusHistory: [{status: 'accepted'}]},
    {deliveryType: 'invalid'}, {status: 'accepted', statusHistory: [{status: 'accepted', by: 'customer'}]}]) {
    const {db, service} = setup(overrides);
    const before = db.data.get('orders/order_1');
    await assert.rejects(service.update('cook', request()), {code: 'failed-precondition'});
    assert.deepEqual(db.data.get('orders/order_1'), before);
  }
});

test('accept and cancel cannot both commit', async () => {
  const {db, service} = setup();
  const results = await Promise.allSettled([
    service.update('cook', request()), service.update('customer', request('cancelled')),
  ]);
  assert.equal(results.filter(result => result.status === 'fulfilled').length, 1);
  assert.equal(results.find(result => result.status === 'rejected').reason.code, 'failed-precondition');
  assert.equal(db.data.get('orders/order_1').statusHistory.length, 2);
});
