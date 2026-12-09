import {readFileSync} from 'node:fs';
import {after, before, beforeEach, test} from 'node:test';
import assert from 'node:assert/strict';
import {assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where, Timestamp} from 'firebase/firestore';

let env;
const db = uid => env.authenticatedContext(uid).firestore();
const subscription = (vendorId = 'cook', extras = {}) => ({vendorId, plan: 'premium', status: 'simulated', renewsAt: null, ...extras});

before(async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Use the Firestore emulator for security tests.');
  env = await initializeTestEnvironment({projectId: 'demo-tabkha',
    firestore: {rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8')}});
});
after(async () => {if (env) await env.cleanup();});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async context => {
    const admin = context.firestore();
    for (const [uid, role] of [['cook', 'cook'], ['other', 'cook'], ['customer', 'customer'], ['admin', 'admin']]) {
      await setDoc(doc(admin, `users/${uid}`), {uid, role, isAdmin: role === 'admin'});
    }
    await setDoc(doc(admin, 'vendors/cook'), {uid: 'cook', isVerified: true, verificationStatus: 'verified'});
    await setDoc(doc(admin, 'insights/cook_2026-11-30'), {vendorId: 'cook', weekOf: Timestamp.now(), text: 'Private insight', metrics: {}});
  });
});

test('a cook may create her own simulated plan, never an active or foreign subscription', async () => {
  await assertSucceeds(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription()));
  await assertSucceeds(updateDoc(doc(db('cook'), 'subscriptions/cook'), {plan: 'free'}));
  await assertFails(updateDoc(doc(db('cook'), 'subscriptions/cook'), {status: 'active'}));
  await assertFails(setDoc(doc(db('cook'), 'subscriptions/other'), subscription('other')));
  await assertFails(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription('other')));
  await assertFails(setDoc(doc(db('customer'), 'subscriptions/customer'), subscription('customer')));
  await assertFails(setDoc(doc(db('other'), 'subscriptions/other'), subscription('other'))); // no kitchen
  await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'subscriptions/cook'), subscription()));
});

test('simulated subscriptions validate schema, ownership, plan and absence of renewal', async () => {
  for (const extras of [{status: 'active'}, {status: 'expired'}, {plan: 'enterprise'},
    {renewsAt: Timestamp.now()}, {vendorId: 'other'}, {paid: true}]) {
    await assertFails(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription('cook', extras)));
  }
  const {renewsAt, ...missing} = subscription();
  assert.equal(renewsAt, null);
  await assertFails(setDoc(doc(db('cook'), 'subscriptions/cook'), missing));
});

test('active Free can be upgraded but an admin-managed active Premium cannot be changed by the cook', async () => {
  await assertSucceeds(setDoc(doc(db('admin'), 'subscriptions/cook'), subscription('cook', {plan: 'free', status: 'active'})));
  await assertSucceeds(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription()));
  await assertSucceeds(setDoc(doc(db('admin'), 'subscriptions/cook'), subscription('cook', {status: 'active'})));
  await assertFails(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription('cook', {plan: 'free'})));
  await assertFails(updateDoc(doc(db('cook'), 'subscriptions/cook'), {status: 'simulated'}));
});

test('subscriptions are private to their owner and admin', async () => {
  await assertSucceeds(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription()));
  await assertSucceeds(getDoc(doc(db('cook'), 'subscriptions/cook')));
  await assertSucceeds(getDoc(doc(db('admin'), 'subscriptions/cook')));
  await assertFails(getDoc(doc(db('other'), 'subscriptions/cook')));
  await assertFails(getDoc(doc(db('customer'), 'subscriptions/cook')));
});

test('Premium owners can query only their own insight; Free, expired and unrelated users cannot', async () => {
  await assertSucceeds(setDoc(doc(db('cook'), 'subscriptions/cook'), subscription()));
  await assertSucceeds(getDoc(doc(db('cook'), 'insights/cook_2026-11-30')));
  const ownQuery = query(collection(db('cook'), 'insights'), where('vendorId', '==', 'cook'));
  assert.equal((await assertSucceeds(getDocs(ownQuery))).size, 1);
  await assertFails(getDocs(collection(db('cook'), 'insights')));
  await assertFails(getDoc(doc(db('other'), 'insights/cook_2026-11-30')));
  await assertSucceeds(getDoc(doc(db('admin'), 'insights/cook_2026-11-30')));
  await assertSucceeds(updateDoc(doc(db('cook'), 'subscriptions/cook'), {plan: 'free'}));
  await assertFails(getDoc(doc(db('cook'), 'insights/cook_2026-11-30')));
  await assertSucceeds(setDoc(doc(db('admin'), 'subscriptions/cook'), subscription('cook',
    {status: 'active', renewsAt: Timestamp.fromMillis(Date.now() - 10000)})));
  await assertFails(getDoc(doc(db('cook'), 'insights/cook_2026-11-30')));
});

test('all clients including admins cannot write insights or access scheduler and generation jobs', async () => {
  for (const uid of ['cook', 'customer', 'admin']) {
    await assertFails(setDoc(doc(db(uid), 'insights/fake'), {vendorId: 'cook', text: 'Forged'}));
    await assertFails(updateDoc(doc(db(uid), 'insights/cook_2026-11-30'), {text: 'Forged'}));
    for (const collectionName of ['insightGenerationJobs', 'weeklyInsightRuns']) {
      await assertFails(setDoc(doc(db(uid), `${collectionName}/fake`), {complete: false}));
      await assertFails(getDoc(doc(db(uid), `${collectionName}/fake`)));
    }
  }
});
