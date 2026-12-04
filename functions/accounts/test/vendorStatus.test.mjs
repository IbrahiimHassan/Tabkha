import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const admin = require('firebase-admin');
const { handleVendorChange, resubmitApplication } = require('../src/vendorStatus');
const { notify } = require('../src/notify');

admin.initializeApp({ projectId: 'demo-tabkha' });
const db = admin.firestore();

/** Records pushes; lets a test mark some tokens as dead. */
function fakeMessaging(deadTokens = []) {
  const sent = [];
  return {
    sent,
    async sendEachForMulticast(msg) {
      sent.push(msg);
      const responses = msg.tokens.map((t) =>
        deadTokens.includes(t)
          ? { success: false, error: { code: 'messaging/registration-token-not-registered' } }
          : { success: true },
      );
      const successCount = responses.filter((r) => r.success).length;
      return { responses, successCount, failureCount: responses.length - successCount };
    },
  };
}

async function clear() {
  for (const col of ['users', 'vendors', 'dishes']) {
    const snap = await db.collection(col).get();
    await Promise.all(snap.docs.map((d) => d.ref.delete()));
  }
}

const vendor = (over = {}) => ({
  uid: 'cook1', kitchenName: 'K', verificationStatus: 'pending', isVerified: false, rejectionReason: null, ...over,
});
const dish = (id, over = {}) => ({ id, vendorId: 'cook1', vendorVerified: false, ...over });

async function seed({ v = vendor(), user = { language: 'en', fcmTokens: ['tok1'] }, dishes = [] } = {}) {
  await db.collection('vendors').doc('cook1').set(v);
  if (user) await db.collection('users').doc('cook1').set(user);
  for (const d of dishes) await db.collection('dishes').doc(d.id).set(d);
}

const vendorVerifiedOf = async (id) => (await db.collection('dishes').doc(id).get()).get('vendorVerified');

beforeEach(clear);

test('approve: all of her dishes become visible, other cooks untouched, cook notified', async () => {
  await seed({
    dishes: [dish('a'), dish('b'), dish('other', { vendorId: 'cook2' })],
  });
  const before = vendor();
  const after = vendor({ verificationStatus: 'verified', isVerified: true });
  const m = fakeMessaging();

  const r = await handleVendorChange(db, m, 'cook1', before, after);

  assert.equal(await vendorVerifiedOf('a'), true);
  assert.equal(await vendorVerifiedOf('b'), true);
  assert.equal(await vendorVerifiedOf('other'), false);
  assert.equal(r.dishesUpdated, 2);
  assert.equal(m.sent.length, 1);
  assert.deepEqual(m.sent[0].tokens, ['tok1']);
  assert.equal(m.sent[0].data.status, 'verified');
  assert.equal(m.sent[0].notification.title, 'You are approved!');
});

test('suspend: dishes are hidden again and she is told', async () => {
  await seed({
    v: vendor({ verificationStatus: 'suspended' }),
    dishes: [dish('a', { vendorVerified: true }), dish('b', { vendorVerified: true })],
  });
  const m = fakeMessaging();
  await handleVendorChange(db, m, 'cook1', vendor({ verificationStatus: 'verified', isVerified: true }), vendor({ verificationStatus: 'suspended' }));

  assert.equal(await vendorVerifiedOf('a'), false);
  assert.equal(await vendorVerifiedOf('b'), false);
  assert.equal(m.sent[0].data.status, 'suspended');
});

test('reject: reason is passed along, dishes stay hidden', async () => {
  await seed({ dishes: [dish('a')] });
  const m = fakeMessaging();
  await handleVendorChange(db, m, 'cook1', vendor(), vendor({ verificationStatus: 'rejected', rejectionReason: 'ID unclear' }));

  assert.equal(await vendorVerifiedOf('a'), false);
  assert.equal(m.sent[0].data.reason, 'ID unclear');
  assert.equal(m.sent[0].data.status, 'rejected');
});

test('notification uses the language saved on the cook (Arabic)', async () => {
  await seed({ user: { language: 'ar', fcmTokens: ['tok1'] } });
  const m = fakeMessaging();
  await handleVendorChange(db, m, 'cook1', vendor(), vendor({ verificationStatus: 'verified', isVerified: true }));
  assert.equal(m.sent[0].notification.title, 'تمت الموافقة عليك!');
});

test('going back to pending hides dishes but sends no notification', async () => {
  await seed({ dishes: [dish('a', { vendorVerified: true })] });
  const m = fakeMessaging();
  await handleVendorChange(db, m, 'cook1', vendor({ verificationStatus: 'rejected' }), vendor());
  assert.equal(await vendorVerifiedOf('a'), false);
  assert.equal(m.sent.length, 0);
});

test('unrelated edit (same status): no notification, nothing rewritten', async () => {
  await seed({ v: vendor({ verificationStatus: 'verified', isVerified: true }), dishes: [dish('a', { vendorVerified: true })] });
  const m = fakeMessaging();
  const same = vendor({ verificationStatus: 'verified', isVerified: true });
  const r = await handleVendorChange(db, m, 'cook1', same, { ...same, kitchenName: 'New name' });
  assert.equal(r.dishesUpdated, 0);
  assert.equal(m.sent.length, 0);
});

test('running the same change twice is harmless', async () => {
  await seed({ dishes: [dish('a')] });
  const before = vendor();
  const after = vendor({ verificationStatus: 'verified', isVerified: true });
  await handleVendorChange(db, fakeMessaging(), 'cook1', before, after);
  const r = await handleVendorChange(db, fakeMessaging(), 'cook1', before, after);
  assert.equal(r.dishesUpdated, 0);
  assert.equal(await vendorVerifiedOf('a'), true);
});

test('status edited by hand with a stale isVerified flag gets repaired', async () => {
  await seed({ v: vendor({ verificationStatus: 'verified', isVerified: false }), dishes: [dish('a')] });
  await handleVendorChange(db, fakeMessaging(), 'cook1', vendor(), vendor({ verificationStatus: 'verified', isVerified: false }));
  assert.equal((await db.collection('vendors').doc('cook1').get()).get('isVerified'), true);
  assert.equal(await vendorVerifiedOf('a'), true);
});

test('more dishes than one batch are all synced', async () => {
  const many = Array.from({ length: 450 }, (_, i) => dish(`d${i}`));
  await seed({ dishes: many });
  const r = await handleVendorChange(db, fakeMessaging(), 'cook1', vendor(), vendor({ verificationStatus: 'verified', isVerified: true }));
  assert.equal(r.dishesUpdated, 450);
  const snap = await db.collection('dishes').where('vendorVerified', '==', true).get();
  assert.equal(snap.size, 450);
});

test('a cook with no device token or no user doc does not break the trigger', async () => {
  await seed({ user: { language: 'en' }, dishes: [dish('a')] });
  await handleVendorChange(db, fakeMessaging(), 'cook1', vendor(), vendor({ verificationStatus: 'verified', isVerified: true }));
  assert.equal(await vendorVerifiedOf('a'), true);

  await db.collection('users').doc('cook1').delete();
  await handleVendorChange(db, fakeMessaging(), 'cook1', vendor({ verificationStatus: 'verified' }), vendor({ verificationStatus: 'suspended' }));
  assert.equal(await vendorVerifiedOf('a'), false);
});

test('deleted vendor is ignored', async () => {
  const r = await handleVendorChange(db, fakeMessaging(), 'cook1', vendor(), null);
  assert.equal(r.skipped, 'deleted');
});

test('notify removes device tokens FCM says are dead', async () => {
  await seed({ user: { language: 'en', fcmTokens: ['good', 'dead'] } });
  const m = fakeMessaging(['dead']);
  const r = await notify(db, m, { userId: 'cook1', title: 't', body: 'b' });
  assert.equal(r.sent, 1);
  assert.equal(r.pruned, 1);
  assert.deepEqual((await db.collection('users').doc('cook1').get()).get('fcmTokens'), ['good']);
});

test('resubmit: rejected -> pending, reason cleared', async () => {
  await seed({ v: vendor({ verificationStatus: 'rejected', rejectionReason: 'blurry' }) });
  await resubmitApplication(db, 'cook1');
  const v = (await db.collection('vendors').doc('cook1').get()).data();
  assert.equal(v.verificationStatus, 'pending');
  assert.equal(v.isVerified, false);
  assert.equal(v.rejectionReason, null);
});

for (const status of ['pending', 'verified', 'suspended']) {
  test(`resubmit is refused for a ${status} cook`, async () => {
    await seed({ v: vendor({ verificationStatus: status, isVerified: status === 'verified' }) });
    await assert.rejects(resubmitApplication(db, 'cook1'), { code: 'failed-precondition' });
    assert.equal((await db.collection('vendors').doc('cook1').get()).get('verificationStatus'), status);
  });
}

test('resubmit with no application at all is refused', async () => {
  await assert.rejects(resubmitApplication(db, 'nobody'), { code: 'not-found' });
});
