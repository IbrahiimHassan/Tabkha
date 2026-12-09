// AL-4 Customer Home: vendorStats and recommendations are read by clients and
// written only by Cloud Functions (Admin SDK, which bypasses these rules).
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, orderBy, query, serverTimestamp, setDoc, updateDoc, where,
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

  test('without a matching delivered order, nobody can write a review', async () => {
    const review = {
      id: 'o2', orderId: 'o2', customerId: 'cust', vendorId: 'cook', rating: 4, comment: '',
    };
    await assertFails(setDoc(doc(db('cust'), 'reviews/o2'), review));
    await assertFails(updateDoc(doc(db('other'), 'reviews/o1'), { rating: 1 }));
    await assertFails(deleteDoc(doc(db('other'), 'reviews/o1')));
    await assertFails(setDoc(doc(db('admin'), 'reviews/o2'), review));
  });
});

// AL-5: preferences/{uid} is the customer's own, with validated fields.
describe('preferences', () => {
  const prefs = (uid, over = {}) => ({
    uid,
    diet: null,
    preferredTags: ['healthy', 'spicy'],
    avoidAllergens: ['nuts'],
    budgetMin: 40,
    budget: 150,
    maxDistance: 5,
    ...over,
  });

  test('a customer creates, reads and updates her own preferences', async () => {
    const ref = doc(db('cust'), 'preferences/cust');
    await assertSucceeds(setDoc(ref, prefs('cust')));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(setDoc(ref, prefs('cust', { budgetMin: null, budget: null, maxDistance: 50 })));
    await assertSucceeds(updateDoc(ref, { preferredTags: [] }));
  });

  test('an older doc with only diet and budget is still valid', async () => {
    await assertSucceeds(
      setDoc(doc(db('cust'), 'preferences/cust'), { uid: 'cust', diet: 'vegetarian', avoidAllergens: [], budget: 120, maxDistance: 10 }),
    );
  });

  test('nobody else reads or writes it', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'preferences/cust'), prefs('cust')));
    for (const uid of ['other', 'cook', 'admin']) {
      await assertFails(getDoc(doc(db(uid), 'preferences/cust')));
      await assertFails(setDoc(doc(db(uid), 'preferences/cust'), prefs('cust')));
    }
    await assertFails(getDoc(doc(anon(), 'preferences/cust')));
    await assertFails(deleteDoc(doc(db('cust'), 'preferences/cust')));
  });

  test('invalid fields are refused', async () => {
    const ref = doc(db('cust'), 'preferences/cust');
    for (const bad of [
      prefs('other'),
      prefs('cust', { extra: true }),
      prefs('cust', { diet: 'x'.repeat(31) }),
      prefs('cust', { preferredTags: 'healthy' }),
      prefs('cust', { preferredTags: Array.from({ length: 11 }, (_, i) => `t${i}`) }),
      prefs('cust', { avoidAllergens: Array.from({ length: 11 }, (_, i) => `a${i}`) }),
      prefs('cust', { budgetMin: -1 }),
      prefs('cust', { budget: 10001 }),
      prefs('cust', { budgetMin: 200, budget: 100 }),
      prefs('cust', { maxDistance: 0 }),
      prefs('cust', { maxDistance: 51 }),
      prefs('cust', { maxDistance: '5' }),
    ]) {
      await assertFails(setDoc(ref, bad), JSON.stringify(bad));
    }
  });
});

// AL-8: the order's customer creates the review once, while it is delivered.
describe('reviews: rate order (AL-8)', () => {
  const review = (orderId, over = {}) => ({
    id: orderId,
    orderId,
    customerId: 'cust',
    vendorId: 'cook',
    rating: 4,
    comment: 'Tasty and on time.',
    customerName: 'Sara',
    highlights: ['tasty', 'on_time'],
    createdAt: serverTimestamp(),
    ...over,
  });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const fs = ctx.firestore();
      await setDoc(doc(fs, 'users/cust'), { uid: 'cust', role: 'customer', name: 'Sara Ali', phone: '+20', isAdmin: false });
      const order = (id, status, customerId = 'cust') =>
        setDoc(doc(fs, `orders/${id}`), { id, customerId, vendorId: 'cook', status, items: [], total: 100 });
      await order('od1', 'delivered');
      await order('od2', 'delivered');
      await order('op1', 'preparing');
      await order('or1', 'rated');
      await order('ox1', 'delivered', 'other');
    });
  });

  test("the order's customer rates her delivered order", async () => {
    await assertSucceeds(setDoc(doc(db('cust'), 'reviews/od1'), review('od1')));
  });

  test('only once: an existing review cannot be overwritten, edited or deleted', async () => {
    await assertSucceeds(setDoc(doc(db('cust'), 'reviews/od1'), review('od1')));
    await assertFails(setDoc(doc(db('cust'), 'reviews/od1'), review('od1', { rating: 1 })));
    await assertFails(updateDoc(doc(db('cust'), 'reviews/od1'), { rating: 1 }));
    await assertFails(deleteDoc(doc(db('cust'), 'reviews/od1')));
  });

  test('not before delivery, not after it is rated, not for missing orders', async () => {
    await assertFails(setDoc(doc(db('cust'), 'reviews/op1'), review('op1')));
    await assertFails(setDoc(doc(db('cust'), 'reviews/or1'), review('or1')));
    await assertFails(setDoc(doc(db('cust'), 'reviews/nope'), review('nope')));
  });

  test("not someone else's order, and not as someone else", async () => {
    await assertFails(setDoc(doc(db('cust'), 'reviews/ox1'), review('ox1')));
    // "other" may rate her own order, but not posing as "cust".
    await assertFails(setDoc(doc(db('other'), 'reviews/ox1'), review('ox1')));
    await assertSucceeds(setDoc(doc(db('other'), 'reviews/ox1'), review('ox1', { customerId: 'other', customerName: 'other' })));
    await assertFails(setDoc(doc(db('cook'), 'reviews/od1'), review('od1', { customerId: 'cook', customerName: 'cook' })));
    await assertFails(setDoc(doc(db('admin'), 'reviews/od1'), review('od1')));
  });

  test('every field is checked', async () => {
    const bad = [
      review('od2', { id: 'od1' }),
      review('od2', { orderId: 'od1' }),
      review('od2', { customerId: 'other' }),
      review('od2', { vendorId: 'someone' }),
      review('od2', { rating: 0 }),
      review('od2', { rating: 6 }),
      review('od2', { rating: 4.5 }),
      review('od2', { comment: 'x'.repeat(301) }),
      review('od2', { highlights: ['a', 'b', 'c', 'd', 'e', 'f'] }),
      review('od2', { customerName: 'Omar' }),
      review('od2', { createdAt: new Date('2020-01-01') }),
      review('od2', { extra: true }),
    ];
    for (const data of bad) {
      await assertFails(setDoc(doc(db('cust'), 'reviews/od2'), data));
    }
    const { rating, ...noRating } = review('od2');
    await assertFails(setDoc(doc(db('cust'), 'reviews/od2'), noRating));
    await assertSucceeds(setDoc(doc(db('cust'), 'reviews/od2'), review('od2', { comment: '', highlights: [] })));
  });
});

