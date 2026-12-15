'use strict';

// A cook's phone number is private (users/{uid} is owner/admin-only). The
// customer of an order may see it once the cook has accepted that order, so
// they can add notes or ask a question.
const SHARED_AFTER_ACCEPT = [
  'accepted', 'preparing', 'ready', 'out_for_delivery', 'picked_up', 'delivered', 'rated',
];

function fail(code, message) {
  const e = new Error(message);
  e.code = code;
  return e;
}

async function getOrderContact(db, uid, data) {
  const orderId = data && typeof data.orderId === 'string' ? data.orderId : '';
  if (!/^[A-Za-z0-9_-]{1,80}$/.test(orderId)) throw fail('invalid-argument', 'Missing order.');

  const orderSnap = await db.doc(`orders/${orderId}`).get();
  if (!orderSnap.exists) throw fail('not-found', 'Order not found.');
  const order = orderSnap.data();
  if (order.customerId !== uid) throw fail('permission-denied', 'This is not your order.');
  if (!SHARED_AFTER_ACCEPT.includes(order.status)) {
    throw fail('failed-precondition', 'The cook has not accepted this order yet.');
  }

  const [user, vendor] = await Promise.all([
    db.doc(`users/${order.vendorId}`).get(),
    db.doc(`vendors/${order.vendorId}`).get(),
  ]);
  const phone = user.exists && typeof user.data().phone === 'string' ? user.data().phone.trim() : '';
  const kitchenName = vendor.exists && typeof vendor.data().kitchenName === 'string' ? vendor.data().kitchenName : '';
  return { phone, kitchenName };
}

module.exports = { getOrderContact, SHARED_AFTER_ACCEPT };
