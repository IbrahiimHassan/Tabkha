// AL-4 Customer Home: vendorStats and recommendations are read by clients and
// written only by Cloud Functions (Admin SDK, which bypasses these rules).
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, orderBy, query, setDoc, updateDoc, where,
} from 'firebase/firestore';

let env;

const user = (uid, role, isAdmin = false) => ({
  uid, role, name: uid, phone: '+20', isAdmin,
});
const stats = (vendorId) => ({
  vendorId, ratingAvg: 4.8, ratingCount: 42, reviewSummary: 'Tasty', summaryAt: null,
});
const ranking = (uid) => ({
  uid, ranking: [{ dishId: 'd1', reason: 'Because you like low-carb' }], generatedAt: null,
});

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
    await setDoc(doc(db, 'users/cust'), user('cust', 'customer'));
    await setDoc(doc(db, 'users/other'), user('other', 'customer'));
    await setDoc(doc(db, 'users/cook'), user('cook', 'cook'));
    await setDoc(doc(db, 'users/admin'), user('admin', 'admin', true));
    await setDoc(doc(db, 'vendors/cook'), {
      uid: 'cook', kitchenName: 'K', isVerified: true, verificationStatus: 'verified',
      geo: { lat: 30.0444, lng: 31.2357, geohash: 'stq4p9' },
    });
    await setDoc(doc(db, 'vendors/pending'), {
      uid: 'pending', kitchenName: 'P', isVerified: false, verificationStatus: 'pending',
      geo: { lat: 30.0444, lng: 31.2357, geohash: 'stq4p9' },
    });
    await setDoc(doc(db, 'vendorStats/cook'), stats('cook'));
    await setDoc(doc(db, 'recommendations/cust'), ranking('cust'));
    await setDoc(doc(db, 'reviews/o1'), {
      id: 'o1', orderId: 'o1', customerId: 'other', vendorId: 'cook', rating: 5,
      comment: 'Lovely', createdAt: null, customerName: 'Omar',
    });
  });
});

const db = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

describe('vendorStats', () => {
  test('any signed-in user can read a cook\'s stats', async () => {
    for (const uid of ['cust', 'other', 'cook', 'admin']) {
      await assertSucceeds(getDoc(doc(db(uid), 'vendorStats/cook')));
    }
  });

  test('a missing stats doc reads as empty, not denied', async () => {
    await assertSucceeds(getDoc(doc(db('cust'), 'vendorStats/new-cook')));
  });

  test('signed-in users can list stats', async () => {
    await assertSucceeds(getDocs(collection(db('cust'), 'vendorStats')));
  });

  test('anonymous clients cannot read', async () => {
    await assertFails(getDoc(doc(anon(), 'vendorStats/cook')));
    await assertFails(getDocs(collection(anon(), 'vendorStats')));
  });

  test('no client can write, not even the cook or an admin', async () => {
    for (const uid of ['cust', 'cook', 'admin']) {
      await assertFails(setDoc(doc(db(uid), 'vendorStats/new-cook'), stats('new-cook')));
      await assertFails(updateDoc(doc(db(uid), 'vendorStats/cook'), { ratingAvg: 5 }));
      await assertFails(deleteDoc(doc(db(uid), 'vendorStats/cook')));
    }
    await assertFails(setDoc(doc(db('cook'), 'vendorStats/cook'), stats('cook')));
  });
});

describe('recommendations', () => {
  test('a customer reads their own cached ranking', async () => {
    await assertSucceeds(getDoc(doc(db('cust'), 'recommendations/cust')));
  });

  test('a customer with nothing cached yet can still read their own doc id', async () => {
    await assertSucceeds(getDoc(doc(db('other'), 'recommendations/other')));
  });

  test('nobody else can read it: other customers, cooks, admins, anonymous', async () => {
    for (const uid of ['other', 'cook', 'admin']) {
      await assertFails(getDoc(doc(db(uid), 'recommendations/cust')));
    }
    await assertFails(getDoc(doc(anon(), 'recommendations/cust')));
  });

  test('the collection cannot be listed', async () => {
    await assertFails(getDocs(collection(db('cust'), 'recommendations')));
  });

  test('no client can write, not even the owner', async () => {
    await assertFails(setDoc(doc(db('cust'), 'recommendations/cust'), ranking('cust')));
    await assertFails(updateDoc(doc(db('cust'), 'recommendations/cust'), { ranking: [] }));
    await assertFails(deleteDoc(doc(db('cust'), 'recommendations/cust')));
    await assertFails(setDoc(doc(db('other'), 'recommendations/other'), ranking('other')));
    await assertFails(setDoc(doc(db('admin'), 'recommendations/cust'), ranking('cust')));
  });
});

describe('nearby cooks query (vendors.geo.geohash)', () => {
  // The shape geoflutterfire_plus sends for one geohash cell.
  const nearby = (fs) => query(
    collection(fs, 'vendors'),
    where('isVerified', '==', true),
    orderBy('geo.geohash'),
  );

  test('a customer can run the verified-only geohash query', async () => {
    await assertSucceeds(getDocs(nearby(db('cust'))));
  });

  test('without the isVerified filter the query is denied', async () => {
    await assertFails(getDocs(query(collection(db('cust'), 'vendors'), orderBy('geo.geohash'))));
  });

  test('anonymous clients cannot run it', async () => {
    await assertFails(getDocs(nearby(anon())));
  });
});

describe('reviews', () => {
  test("any signed-in user can read a review and a cook's reviews", async () => {
    for (const uid of ['cust', 'other', 'cook', 'admin']) {
      await assertSucceeds(getDoc(doc(db(uid), 'reviews/o1')));
    }
    await assertSucceeds(
      getDocs(query(collection(db('cust'), 'reviews'), where('vendorId', '==', 'cook'))),
    );
  });

  test('anonymous clients cannot read', async () => {
    await assertFails(getDoc(doc(anon(), 'reviews/o1')));
    await assertFails(getDocs(collection(anon(), 'reviews')));
  });

  test('no client writes until AL-8 adds the rate-order rule', async () => {
    const review = {
      id: 'o2', orderId: 'o2', customerId: 'cust', vendorId: 'cook', rating: 4, comment: '',
    };
    await assertFails(setDoc(doc(db('cust'), 'reviews/o2'), review));
    await assertFails(updateDoc(doc(db('other'), 'reviews/o1'), { rating: 1 }));
    await assertFails(deleteDoc(doc(db('other'), 'reviews/o1')));
    await assertFails(setDoc(doc(db('admin'), 'reviews/o2'), review));
  });
});
