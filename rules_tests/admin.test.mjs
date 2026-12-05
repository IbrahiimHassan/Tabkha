// AL-2 admin review: the one cross-owner write. An admin's decision updates
// exactly vendors/{uid}.verificationStatus and rejectionReason (the app's
// verificationUpdate); onVendorStatusChange then fixes isVerified and dishes.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where,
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
