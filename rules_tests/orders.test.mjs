import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import {after, before, beforeEach, test} from 'node:test';
import assert from 'node:assert/strict';
import {assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {collection, deleteDoc, doc, getDoc, getDocs, onSnapshot, query, setDoc, updateDoc, where} from 'firebase/firestore';

const require = createRequire(new URL('../functions/package.json', import.meta.url));
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {OrderStatusService} = require('./lib/orders/service');
const {OrderEventService} = require('./lib/orders/events');
const projectId = 'demo-tabkha';
let env, app, admin, service;
const input = (status = 'accepted', expectedStatus = 'placed') => ({orderId: 'o1', status, expectedStatus});
const db = uid => env.authenticatedContext(uid).firestore();

before(async () => {
  // Never run Admin SDK tests against a cloud database accidentally.
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Run this suite through the Firestore emulator.');
  env = await initializeTestEnvironment({projectId,
    firestore: {rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8')}});
  app = initializeApp({projectId}, 'order-status-tests');
  admin = getFirestore(app);
  service = new OrderStatusService(admin);
});

after(async () => {
  if (env) await env.cleanup();
  if (app) await deleteApp(app);
});

beforeEach(async () => {
  await env.clearFirestore();
  const at = Timestamp.now();
  const batch = admin.batch();
  for (const [uid, role] of [['customer', 'customer'], ['other', 'customer'],
    ['cook', 'cook'], ['cook2', 'cook'], ['admin', 'admin']]) {
    batch.set(admin.doc(`users/${uid}`), {uid, role, isAdmin: role === 'admin'});
  }
  batch.set(admin.doc('vendors/cook'), {uid: 'cook', isVerified: true, verificationStatus: 'verified'});
  batch.set(admin.doc('orders/o1'), {
    id: 'o1', customerId: 'customer', vendorId: 'cook', deliveryType: 'delivery', paymentMethod: 'card',
    items: [], subtotal: 100, total: 115, commission: 10, createdAt: at, updatedAt: at,
    status: 'placed', statusHistory: [{status: 'placed', at, by: 'customer'}],
  });
  await batch.commit();
});

test('only owning customer, owning cook and admin can read an order', async () => {
  for (const uid of ['customer', 'cook', 'admin']) {
    await assertSucceeds(getDoc(doc(db(uid), 'orders/o1')));
  }
  for (const uid of ['other', 'cook2']) {
    await assertFails(getDoc(doc(db(uid), 'orders/o1')));
  }
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'orders/o1')));
});

test('owner-filtered queries succeed; unfiltered or foreign queries fail', async () => {
  for (const [uid, field] of [['customer', 'customerId'], ['cook', 'vendorId']]) {
    const snapshot = await assertSucceeds(getDocs(query(collection(db(uid), 'orders'), where(field, '==', uid))));
    assert.equal(snapshot.size, 1);
    await assertFails(getDocs(collection(db(uid), 'orders')));
  }
  await assertFails(getDocs(query(collection(db('other'), 'orders'), where('customerId', '==', 'customer'))));
});

test('no client, including an admin, can create, change or delete orders', async () => {
  for (const uid of ['customer', 'cook', 'other', 'admin']) {
    const client = db(uid);
    await assertFails(setDoc(doc(client, 'orders/new'), {customerId: uid, vendorId: uid, status: 'placed'}));
    await assertFails(updateDoc(doc(client, 'orders/o1'), {status: 'accepted', statusHistory: []}));
    await assertFails(updateDoc(doc(client, 'orders/o1'), {total: 0}));
    await assertFails(deleteDoc(doc(client, 'orders/o1')));
  }
});

test('checkout and payment internals remain server-only', async () => {
  for (const name of ['checkoutDetails', 'checkoutQuotes', 'checkoutCapacity', 'paymentAttempts', 'paymentEvents', 'paymobOrders']) {
    await admin.doc(`${name}/private`).set({customerId: 'customer', vendorId: 'cook'});
    for (const uid of ['customer', 'cook', 'admin']) {
      await assertFails(getDoc(doc(db(uid), `${name}/private`)));
      await assertFails(setDoc(doc(db(uid), `${name}/new`), {customerId: uid}));
    }
  }
});

test('ledger is readable only by its cook and admins; every client write is denied', async () => {
  await admin.doc('ledger/o1').set({orderId: 'o1', vendorId: 'cook', gross: 100, commission: 10, net: 90});
  for (const uid of ['cook', 'admin']) {
    await assertSucceeds(getDoc(doc(db(uid), 'ledger/o1')));
    await assertSucceeds(getDocs(query(collection(db(uid), 'ledger'), where('vendorId', '==', 'cook'))));
  }
  for (const uid of ['customer', 'other', 'cook2']) {
    await assertFails(getDoc(doc(db(uid), 'ledger/o1')));
  }
  for (const uid of ['customer', 'cook', 'admin']) {
    await assertFails(setDoc(doc(db(uid), 'ledger/new'), {vendorId: uid}));
    await assertFails(updateDoc(doc(db(uid), 'ledger/o1'), {net: 999}));
    await assertFails(deleteDoc(doc(db(uid), 'ledger/o1')));
    await assertFails(getDoc(doc(db(uid), 'orderNotificationEvents/private')));
    await assertFails(setDoc(doc(db(uid), 'orderNotificationEvents/new'), {state: 'complete'}));
  }
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'ledger/o1')));
});

test('real concurrent delivery handlers record exactly one immutable ledger entry', async () => {
  const at = Timestamp.now();
  const delivered = {vendorId: 'cook', subtotal: 100.25, commission: 10.03,
    statusHistory: [{status: 'delivered', at}]};
  const events = new OrderEventService(admin, {sendEachForMulticast: async () => { throw new Error('unused'); }});
  await Promise.all(Array.from({length: 8}, () => events.recordDelivery('o1', delivered)));
  assert.deepEqual((await admin.doc('ledger/o1').get()).data(), {orderId: 'o1', vendorId: 'cook',
    gross: 100.25, commission: 10.03, net: 90.22, createdAt: at});
  assert.equal((await admin.collection('ledger').get()).size, 1);
});

test('real Firestore retries competing accept/cancel transactions with only one winner', async () => {
  const results = await Promise.allSettled([
    service.update('cook', input()), service.update('customer', input('cancelled')),
  ]);
  assert.equal(results.filter(result => result.status === 'fulfilled').length, 1);
  assert.equal(results.find(result => result.status === 'rejected').reason.code, 'failed-precondition');
  const order = (await admin.doc('orders/o1').get()).data();
  const winner = results[0].status === 'fulfilled' ? 'accepted' : 'cancelled';
  assert.equal(order.status, winner);
  assert.equal(order.statusHistory.length, 2);
  assert.equal(order.statusHistory.at(-1).by, winner === 'accepted' ? 'cook' : 'customer');
  assert.ok(order.updatedAt.isEqual(order.statusHistory.at(-1).at));
});

test('concurrent retries commit one history entry, even for a terminal cancellation', async () => {
  const results = await Promise.all(Array.from({length: 4}, () => service.update('customer', input('cancelled'))));
  assert.equal(results.filter(result => result.changed).length, 1);
  const order = (await admin.doc('orders/o1').get()).data();
  assert.equal(order.status, 'cancelled');
  assert.equal(order.statusHistory.length, 2);
  await assert.rejects(service.update('cook', input()), {code: 'failed-precondition'});
});

test('failed backend validation leaves status, history and timestamp untouched', async () => {
  const before = (await admin.doc('orders/o1').get()).data();
  await assert.rejects(service.update('cook', input('ready')), {code: 'failed-precondition'});
  await assert.rejects(service.update('cook2', input()), {code: 'permission-denied'});
  await admin.doc('vendors/cook').update({verificationStatus: 'suspended'});
  await assert.rejects(service.update('cook', input()), {code: 'permission-denied'});
  assert.deepEqual((await admin.doc('orders/o1').get()).data(), before);
});

function observe(uid) {
  const seen = new Set();
  const waits = new Map();
  const stop = onSnapshot(doc(db(uid), 'orders/o1'), snapshot => {
    const status = snapshot.data()?.status;
    seen.add(status);
    waits.get(status)?.resolve();
  }, error => {
    for (const wait of waits.values()) wait.reject(error);
  });
  return {stop, until: status => seen.has(status) ? Promise.resolve() : new Promise((resolve, reject) => {
    waits.set(status, {resolve, reject});
  })};
}

test('both customer and cook listeners receive the committed backend status', {timeout: 15000}, async () => {
  const customer = observe('customer');
  const cook = observe('cook');
  try {
    await Promise.all([customer.until('placed'), cook.until('placed')]);
    await service.update('cook', input());
    await Promise.all([customer.until('accepted'), cook.until('accepted')]);
  } finally {
    customer.stop();
    cook.stop();
  }
});
