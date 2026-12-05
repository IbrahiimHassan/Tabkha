// AL-2 admin review: the one cross-owner write. An admin's decision updates
// exactly vendors/{uid}.verificationStatus and rejectionReason (the app's
// verificationUpdate); onVendorStatusChange then fixes isVerified and dishes.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, updateDoc, where,
} from 'firebase/firestore';

let env;

const user = (uid, role, isAdmin = false) => ({
  uid, role, name: uid, phone: '+20', isAdmin,
});
const vendor = (uid, over = {}) => ({
  uid, kitchenName: 'K', bio: '', address: 'a',
  verificationStatus: 'pending', isVerified: false, rejectionReason: null,
  dailyCapacity: 10, cutoffTime: '18:00', ...over,
});

// Exactly what FirestoreVerificationWriter sends.
const approve = { verificationStatus: 'verified', rejectionReason: null };
const reject = { verificationStatus: 'rejected', rejectionReason: 'The ID photo is blurry.' };

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-tabkha',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/admin'), user('admin', 'admin', true));
    await setDoc(doc(db, 'users/cook'), user('cook', 'cook'));
    await setDoc(doc(db, 'users/cust'), user('cust', 'customer'));
    await setDoc(doc(db, 'vendors/cook'), vendor('cook'));
    await setDoc(doc(db, 'promoCodes/WELCOME10'), {
      code: 'WELCOME10', percent: 10, maxUses: 100, usedCount: 84, active: true,
    });
    await setDoc(doc(db, 'dishes/d1'), {
      id: 'd1', vendorId: 'cook', vendorVerified: false, titleEn: 'x', price: 1,
    });
  });
});

const db = (uid) => env.authenticatedContext(uid).firestore();

describe('admin decision on vendors/{uid}', () => {
  test('an admin can approve or reject with exactly the two fields', async () => {
    await assertSucceeds(updateDoc(doc(db('admin'), 'vendors/cook'), reject));
    await assertSucceeds(updateDoc(doc(db('admin'), 'vendors/cook'), approve));
  });

  test('the cook cannot decide on her own application', async () => {
    await assertFails(updateDoc(doc(db('cook'), 'vendors/cook'), approve));
    await assertFails(updateDoc(doc(db('cook'), 'vendors/cook'), reject));
  });

  test('a customer cannot decide', async () => {
    await assertFails(updateDoc(doc(db('cust'), 'vendors/cook'), approve));
  });

  test('even an admin cannot change the uid', async () => {
    await assertFails(updateDoc(doc(db('admin'), 'vendors/cook'), { ...approve, uid: 'other' }));
  });
});

describe('AL-3 suspend / reinstate: verificationStatus only', () => {
  test('an admin can suspend and reinstate with one field', async () => {
    await env.withSecurityRulesDisabled((ctx) => updateDoc(
      doc(ctx.firestore(), 'vendors/cook'),
      { verificationStatus: 'verified', isVerified: true },
    ));
    await assertSucceeds(updateDoc(doc(db('admin'), 'vendors/cook'), { verificationStatus: 'suspended' }));
    await assertSucceeds(updateDoc(doc(db('admin'), 'vendors/cook'), { verificationStatus: 'verified' }));
  });

  test('a cook cannot suspend or reinstate herself', async () => {
    await assertFails(updateDoc(doc(db('cook'), 'vendors/cook'), { verificationStatus: 'suspended' }));
    await assertFails(updateDoc(doc(db('cook'), 'vendors/cook'), { verificationStatus: 'verified' }));
  });

  test('a customer cannot suspend a kitchen', async () => {
    await assertFails(updateDoc(doc(db('cust'), 'vendors/cook'), { verificationStatus: 'suspended' }));
  });
});

describe('what the admin screens read', () => {
  test('the queue: vendors by status', async () => {
    await assertSucceeds(
      getDocs(query(collection(db('admin'), 'vendors'), where('verificationStatus', '==', 'pending'))),
    );
    await assertFails(
      getDocs(query(collection(db('cust'), 'vendors'), where('verificationStatus', '==', 'pending'))),
    );
  });

  test('applicant details from users', async () => {
    await assertSucceeds(getDoc(doc(db('admin'), 'users/cook')));
    await assertFails(getDoc(doc(db('cust'), 'users/cook')));
  });

  test('dish counts for an unverified cook', async () => {
    await assertSucceeds(
      getDocs(query(collection(db('admin'), 'dishes'), where('vendorId', '==', 'cook'))),
    );
  });
});

// AL-9: promoCodes is Islam's collection. Admins manage codes; usedCount is
// only written by the checkout Cloud Function (Admin SDK, not these rules).
describe('promoCodes (admin only, usedCount untouchable)', () => {
  const summer = { code: 'SUMMER20', percent: 20, maxUses: 150, usedCount: 0, active: true };

  test('an admin can read, list and create a valid code', async () => {
    await assertSucceeds(getDoc(doc(db('admin'), 'promoCodes/WELCOME10')));
    await assertSucceeds(getDocs(collection(db('admin'), 'promoCodes')));
    await assertSucceeds(setDoc(doc(db('admin'), 'promoCodes/SUMMER20'), summer));
  });

  test('create must match the doc id, format and limits, and start unused', async () => {
    const bad = [
      ['SUMMER20', { ...summer, code: 'OTHER' }],
      ['summer20', { ...summer, code: 'summer20' }],
      ['AB', { ...summer, code: 'AB' }],
      ['SUMMER20', { ...summer, usedCount: 5 }],
      ['SUMMER20', { ...summer, percent: 0 }],
      ['SUMMER20', { ...summer, percent: 101 }],
      ['SUMMER20', { ...summer, maxUses: 0 }],
      ['SUMMER20', { ...summer, maxUses: 100001 }],
      ['SUMMER20', { ...summer, expiresAt: 'tomorrow' }],
    ];
    for (const [id, data] of bad) {
      await assertFails(setDoc(doc(db('admin'), `promoCodes/${id}`), data));
    }
  });

  test('an admin can edit percent, maxUses and active, never usedCount or code', async () => {
    const ref = doc(db('admin'), 'promoCodes/WELCOME10');
    await assertSucceeds(updateDoc(ref, { percent: 15, maxUses: 200, active: false }));
    await assertFails(updateDoc(ref, { usedCount: 0 }));
    await assertFails(updateDoc(ref, { usedCount: 85 }));
    await assertFails(updateDoc(ref, { code: 'WELCOME20' }));
    await assertFails(updateDoc(ref, { maxUses: 83 }), 'below usedCount 84');
    await assertSucceeds(updateDoc(ref, { maxUses: 84 }));
    await assertFails(updateDoc(ref, { percent: 0 }));
  });

  test('overwriting an existing code with set() counts as an update and cannot reset usedCount', async () => {
    await assertFails(setDoc(doc(db('admin'), 'promoCodes/WELCOME10'),
      { code: 'WELCOME10', percent: 50, maxUses: 500, usedCount: 0, active: true }));
  });

  test('nobody deletes codes', async () => {
    await assertFails(deleteDoc(doc(db('admin'), 'promoCodes/WELCOME10')));
  });

  test('customers and cooks cannot read or write codes', async () => {
    for (const uid of ['cust', 'cook']) {
      await assertFails(getDoc(doc(db(uid), 'promoCodes/WELCOME10')));
      await assertFails(getDocs(collection(db(uid), 'promoCodes')));
      await assertFails(setDoc(doc(db(uid), 'promoCodes/SUMMER20'), summer));
      await assertFails(updateDoc(doc(db(uid), 'promoCodes/WELCOME10'), { active: false }));
    }
  });
});
