import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const { getOrderContact } = createRequire(import.meta.url)('../src/orderContact');

const make = (docs) => ({ doc: (path) => ({ get: async () => ({ exists: path in docs, data: () => docs[path] }) }) });
const base = (status, extra = {}) => make({
  'orders/o1': { customerId: 'cust', vendorId: 'cook', status, ...extra },
  'users/cook': { phone: ' +20 100 555 1234 ' },
  'vendors/cook': { kitchenName: 'Hagouga' },
});
const code = async (p) => { try { await p; return null; } catch (e) { return e.code; } };

test('the customer gets the phone and kitchen name once the cook accepted', async () => {
  for (const s of ['accepted', 'preparing', 'ready', 'out_for_delivery', 'picked_up', 'delivered', 'rated']) {
    assert.deepEqual(await getOrderContact(base(s), 'cust', { orderId: 'o1' }), { phone: '+20 100 555 1234', kitchenName: 'Hagouga' }, s);
  }
});
test('nothing is shared before acceptance or after rejection/cancellation', async () => {
  for (const s of ['placed', 'rejected', 'cancelled']) {
    assert.equal(await code(getOrderContact(base(s), 'cust', { orderId: 'o1' })), 'failed-precondition', s);
  }
});
test('only the order\'s own customer may ask', async () => {
  assert.equal(await code(getOrderContact(base('accepted'), 'someone-else', { orderId: 'o1' })), 'permission-denied');
  assert.equal(await code(getOrderContact(base('accepted'), 'cook', { orderId: 'o1' })), 'permission-denied');
});
test('bad input and missing orders', async () => {
  for (const d of [undefined, {}, { orderId: 5 }, { orderId: '' }, { orderId: 'a/b' }]) {
    assert.equal(await code(getOrderContact(base('accepted'), 'cust', d)), 'invalid-argument', JSON.stringify(d));
  }
  assert.equal(await code(getOrderContact(base('accepted'), 'cust', { orderId: 'zzz' })), 'not-found');
});
test('a cook with no phone gives an empty string, not an error', async () => {
  const db = make({ 'orders/o1': { customerId: 'cust', vendorId: 'cook', status: 'accepted' }, 'users/cook': {}, 'vendors/cook': { kitchenName: 'K' } });
  assert.deepEqual(await getOrderContact(db, 'cust', { orderId: 'o1' }), { phone: '', kitchenName: 'K' });
});
