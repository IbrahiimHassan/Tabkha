import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc, updateDoc } from 'firebase/firestore';
import { getBytes, ref, uploadBytes } from 'firebase/storage';

let env;

const user = (uid, role, isAdmin = false) => ({
  uid, role, name: uid, phone: '+20', isAdmin,
});
const vendor = (uid, over = {}) => ({
  uid, kitchenName: 'K', bio: '', address: 'a',
  verificationStatus: 'pending', isVerified: false, rejectionReason: null,
  dailyCapacity: 10, cutoffTime: '18:00', ...over,
});

const dish = (id, vendorId, vendorVerified) => ({
  id, vendorId, vendorVerified, titleAr: 'ط', titleEn: 'Dish', descAr: '', descEn: '',
  price: 50, photoUrl: null, tags: [], allergens: [], servings: 2, isAvailable: true,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-tabkha',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
    storage: { rules: readFileSync('../storage.rules', 'utf8') },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/cust'), user('cust', 'customer'));
    await setDoc(doc(db, 'users/other'), user('other', 'customer'));
    await setDoc(doc(db, 'users/cook'), user('cook', 'cook'));
    await setDoc(doc(db, 'users/cook2'), user('cook2', 'cook'));
    await setDoc(doc(db, 'users/admin'), user('admin', 'admin', true));
    await setDoc(doc(db, 'vendors/cook'), vendor('cook'));
    await setDoc(doc(db, 'vendors/cook2'), vendor('cook2', { isVerified: true, verificationStatus: 'verified' }));
    await setDoc(doc(db, 'dishes/d1'), dish('d1', 'cook2', true));
    await setDoc(doc(db, 'dishes/d2'), dish('d2', 'cook', false));
  });
});

const db = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

describe('users', () => {
  test('anonymous clients can neither read nor write', async () => {
    await assertFails(getDoc(doc(anon(), 'users/cust')));
    await assertFails(setDoc(doc(anon(), 'users/new'), user('new', 'customer')));
  });

  test('a user registers their own document as customer or cook', async () => {
    await assertSucceeds(setDoc(doc(db('n1'), 'users/n1'), user('n1', 'customer')));
    await assertSucceeds(setDoc(doc(db('n2'), 'users/n2'), user('n2', 'cook')));
  });

  test('nobody can register as admin or with isAdmin true', async () => {
    await assertFails(setDoc(doc(db('n1'), 'users/n1'), user('n1', 'admin')));
    await assertFails(setDoc(doc(db('n1'), 'users/n1'), user('n1', 'customer', true)));
    await assertFails(setDoc(doc(db('n1'), 'users/n1'), user('n1', 'cook', true)));
  });

  test('a user cannot create a document for someone else', async () => {
    await assertFails(setDoc(doc(db('n1'), 'users/n2'), user('n2', 'customer')));
    await assertFails(setDoc(doc(db('n1'), 'users/n1'), user('someone-else', 'customer')));
  });

  test('role is immutable, even for the owner', async () => {
    await assertFails(updateDoc(doc(db('cust'), 'users/cust'), { role: 'cook' }));
    await assertFails(updateDoc(doc(db('cook'), 'users/cook'), { role: 'customer' }));
  });

  test('isAdmin and uid cannot be written by a client or by an admin', async () => {
    await assertFails(updateDoc(doc(db('cust'), 'users/cust'), { isAdmin: true }));
    await assertFails(updateDoc(doc(db('admin'), 'users/cust'), { isAdmin: true }));
    await assertFails(updateDoc(doc(db('cust'), 'users/cust'), { uid: 'x' }));
  });

  test('an admin cannot grant the admin role either', async () => {
    await assertFails(updateDoc(doc(db('admin'), 'users/cust'), { role: 'admin' }));
  });

  test('profile fields are editable by the owner only', async () => {
    await assertSucceeds(updateDoc(doc(db('cust'), 'users/cust'), { name: 'New' }));
    await assertFails(updateDoc(doc(db('other'), 'users/cust'), { name: 'Hacked' }));
  });

  test('read: owner and admin yes, other users no', async () => {
    await assertSucceeds(getDoc(doc(db('cust'), 'users/cust')));
    await assertSucceeds(getDoc(doc(db('admin'), 'users/cust')));
    await assertFails(getDoc(doc(db('other'), 'users/cust')));
  });

  test('users cannot be deleted from the client', async () => {
    await assertFails(deleteDoc(doc(db('cust'), 'users/cust')));
  });
});

describe('vendors', () => {
  test('verified kitchens are readable by any signed-in user, not anonymous', async () => {
    await assertSucceeds(getDoc(doc(db('cust'), 'vendors/cook2')));
    await assertFails(getDoc(doc(anon(), 'vendors/cook2')));
  });

  test('unverified kitchens are readable by owner and admin only', async () => {
    await assertSucceeds(getDoc(doc(db('cook'), 'vendors/cook')));
    await assertSucceeds(getDoc(doc(db('admin'), 'vendors/cook')));
    await assertFails(getDoc(doc(db('cust'), 'vendors/cook')));
  });

  test('a cook creates their own kitchen as pending and unverified', async () => {
    await env.withSecurityRulesDisabled((c) => deleteDoc(doc(c.firestore(), 'vendors/cook')));
    await assertSucceeds(setDoc(doc(db('cook'), 'vendors/cook'), vendor('cook')));
  });

  test('the onboarding submission (with photo fields and pledge) is accepted', async () => {
    await env.withSecurityRulesDisabled((c) => deleteDoc(doc(c.firestore(), 'vendors/cook')));
    await assertSucceeds(setDoc(doc(db('cook'), 'vendors/cook'), vendor('cook', {
      geo: { lat: 30.04, lng: 31.23, geohash: 'stq4s3x' },
      idPhotoPath: 'vendors/cook/private/id.jpg',
      kitchenPhotoUrls: ['https://example.com/k0.jpg'],
      hygienePledge: true,
    })));
  });

  test('a cook cannot create a kitchen already verified or approved', async () => {
    await env.withSecurityRulesDisabled((c) => deleteDoc(doc(c.firestore(), 'vendors/cook')));
    await assertFails(setDoc(doc(db('cook'), 'vendors/cook'), vendor('cook', { isVerified: true })));
    await assertFails(setDoc(doc(db('cook'), 'vendors/cook'), vendor('cook', { verificationStatus: 'verified' })));
  });

  test('a customer cannot create a kitchen, nor a cook one for another uid', async () => {
    await assertFails(setDoc(doc(db('cust'), 'vendors/cust'), vendor('cust')));
    await assertFails(setDoc(doc(db('cook'), 'vendors/cook3'), vendor('cook3')));
  });

  test('the owner edits profile fields', async () => {
    await assertSucceeds(updateDoc(doc(db('cook'), 'vendors/cook'), { bio: 'Hello', dailyCapacity: 20 }));
  });

  test('the owner cannot change isVerified, verificationStatus or rejectionReason', async () => {
    const r = doc(db('cook'), 'vendors/cook');
    await assertFails(updateDoc(r, { isVerified: true }));
    await assertFails(updateDoc(r, { verificationStatus: 'verified' }));
    await assertFails(updateDoc(r, { rejectionReason: 'x' }));
  });

  test('a rejected cook cannot flip themselves back to verified', async () => {
    await env.withSecurityRulesDisabled((c) =>
      updateDoc(doc(c.firestore(), 'vendors/cook'), { verificationStatus: 'rejected' }));
    await assertFails(updateDoc(doc(db('cook'), 'vendors/cook'), { verificationStatus: 'verified', isVerified: true }));
  });

  test("another user cannot edit someone else's kitchen", async () => {
    await assertFails(updateDoc(doc(db('cook2'), 'vendors/cook'), { bio: 'x' }));
    await assertFails(updateDoc(doc(db('cust'), 'vendors/cook'), { bio: 'x' }));
  });

  test('an admin can approve and reject, but not change uid', async () => {
    const r = doc(db('admin'), 'vendors/cook');
    await assertSucceeds(updateDoc(r, { verificationStatus: 'verified', isVerified: true }));
    await assertSucceeds(updateDoc(r, { verificationStatus: 'rejected', isVerified: false, rejectionReason: 'Blurry ID' }));
    await assertFails(updateDoc(r, { uid: 'other' }));
  });

  test('kitchens cannot be deleted from the client', async () => {
    await assertFails(deleteDoc(doc(db('cook'), 'vendors/cook')));
  });
});

describe('dishes', () => {
  test('anonymous clients cannot read dishes', async () => {
    await assertFails(getDoc(doc(anon(), 'dishes/d1')));
  });

  test('verified dishes are readable by any signed-in user', async () => {
    await assertSucceeds(getDoc(doc(db('cust'), 'dishes/d1')));
  });

  test('unverified dishes are readable by their owner and admins only', async () => {
    await assertSucceeds(getDoc(doc(db('cook'), 'dishes/d2')));
    await assertSucceeds(getDoc(doc(db('admin'), 'dishes/d2')));
    await assertFails(getDoc(doc(db('cust'), 'dishes/d2')));
    await assertFails(getDoc(doc(db('cook2'), 'dishes/d2')));
  });

  test('the owner edits listing fields and toggles availability', async () => {
    await assertSucceeds(updateDoc(doc(db('cook2'), 'dishes/d1'), { titleEn: 'New', price: 99, servings: 3 }));
    await assertSucceeds(updateDoc(doc(db('cook2'), 'dishes/d1'), { isAvailable: false }));
  });

  test('the owner cannot change vendorId, vendorVerified or id', async () => {
    const r = doc(db('cook'), 'dishes/d2');
    await assertFails(updateDoc(r, { vendorVerified: true }));
    await assertFails(updateDoc(r, { vendorId: 'cook2' }));
    await assertFails(updateDoc(r, { id: 'other' }));
  });

  test("nobody else can edit or delete someone else's dish", async () => {
    await assertFails(updateDoc(doc(db('cook'), 'dishes/d1'), { price: 1 }));
    await assertFails(updateDoc(doc(db('cust'), 'dishes/d1'), { price: 1 }));
    await assertFails(deleteDoc(doc(db('cook'), 'dishes/d1')));
  });

  test('the owner can delete their own dish', async () => {
    await assertSucceeds(deleteDoc(doc(db('cook2'), 'dishes/d1')));
  });

  test('clients cannot create dishes directly (published by Functions)', async () => {
    await assertFails(setDoc(doc(db('cook'), 'dishes/new'), dish('new', 'cook', false)));
    await assertFails(setDoc(doc(db('cust'), 'dishes/new'), dish('new', 'cust', false)));
  });
});

describe('storage', () => {
  const png = (bytes = 16) => new Uint8Array(bytes);
  const upload = (uid, path, data = png(), contentType = 'image/png') =>
    uploadBytes(ref(env.authenticatedContext(uid).storage(), path), data, { contentType });
  const seed = (path) => env.withSecurityRulesDisabled((c) =>
    uploadBytes(ref(c.storage(), path), png(), { contentType: 'image/png' }));

  test('a cook uploads their own ID photo', async () => {
    await assertSucceeds(upload('cook', 'vendors/cook/private/id.png'));
  });

  test('ID photos are readable by the owner and admins only', async () => {
    await seed('vendors/cook/private/id.png');
    const get = (uid) => getBytes(ref(env.authenticatedContext(uid).storage(), 'vendors/cook/private/id.png'));
    await assertSucceeds(get('cook'));
    await assertSucceeds(get('admin'));
    await assertFails(get('cust'));
    await assertFails(get('cook2'));
    await assertFails(getBytes(ref(env.unauthenticatedContext().storage(), 'vendors/cook/private/id.png')));
  });

  test("nobody can upload into another cook's folder", async () => {
    await assertFails(upload('cook2', 'vendors/cook/private/id.png'));
    await assertFails(upload('admin', 'vendors/cook/private/id.png'));
  });

  test('a customer cannot upload cook files', async () => {
    await assertFails(upload('cust', 'vendors/cust/private/id.png'));
    await assertFails(upload('cust', 'dishes/cust/d.png'));
  });

  test('only images under 5 MB are accepted', async () => {
    await assertFails(upload('cook', 'vendors/cook/private/id.pdf', png(), 'application/pdf'));
    await assertFails(upload('cook', 'vendors/cook/private/big.png', png(6 * 1024 * 1024)));
  });

  test('kitchen and dish photos are readable by signed-in users', async () => {
    await seed('vendors/cook/public/k.png');
    await seed('dishes/cook/d.png');
    const s = env.authenticatedContext('cust').storage();
    await assertSucceeds(getBytes(ref(s, 'vendors/cook/public/k.png')));
    await assertSucceeds(getBytes(ref(s, 'dishes/cook/d.png')));
    await assertFails(getBytes(ref(env.unauthenticatedContext().storage(), 'dishes/cook/d.png')));
  });

  test('any signed-in user, customers included, uploads their own profile photo', async () => {
    await assertSucceeds(upload('cust', 'users/cust/profile.jpg', png(), 'image/jpeg'));
    await assertSucceeds(upload('cook', 'users/cook/profile.jpg', png(), 'image/jpeg'));
  });

  test("nobody uploads into another user's profile folder", async () => {
    await assertFails(upload('cust', 'users/other/profile.jpg'));
    await assertFails(upload('admin', 'users/cust/profile.jpg'));
    await assertFails(uploadBytes(ref(env.unauthenticatedContext().storage(), 'users/cust/profile.jpg'), png(), { contentType: 'image/png' }));
  });

  test('profile photos accept images under 5 MB only', async () => {
    await assertFails(upload('cust', 'users/cust/profile.pdf', png(), 'application/pdf'));
    await assertFails(upload('cust', 'users/cust/big.png', png(6 * 1024 * 1024)));
  });

  test('a profile photo is readable by its owner and admins only', async () => {
    await seed('users/cust/profile.jpg');
    const get = (uid) => getBytes(ref(env.authenticatedContext(uid).storage(), 'users/cust/profile.jpg'));
    await assertSucceeds(get('cust'));
    await assertSucceeds(get('admin'));
    await assertFails(get('other'));
    await assertFails(get('cook'));
    await assertFails(getBytes(ref(env.unauthenticatedContext().storage(), 'users/cust/profile.jpg')));
  });

  test('unknown paths are denied', async () => {
    await assertFails(upload('cook', 'random/cook/x.png'));
  });
});
