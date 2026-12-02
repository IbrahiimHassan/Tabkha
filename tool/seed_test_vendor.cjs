// Run: npx --yes --package firebase-tools@15.37.0 --call "node tool/seed_test_vendor.cjs"
// Uses Firebase CLI sign-in. Creates only the named development cook and dishes.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const bins = process.env.PATH.split(path.delimiter);
const base = bins.flatMap(bin => [path.resolve(bin, '../firebase-tools/lib'),
  path.join(bin, 'node_modules/firebase-tools/lib')]).find(dir => fs.existsSync(path.join(dir, 'requireAuth.js')));
if (!base) throw new Error('Run this script using the npx command at the top of this file.');
const auth = require(path.join(base, 'auth'));
const {requireAuth} = require(path.join(base, 'requireAuth'));
const {Client} = require(path.join(base, 'apiv2'));
const project = 'tabkha-9f4cd';
const vendorId = 'stitch_om_ahmed';
const vendor = {uid: vendorId, kitchenName: 'Om Ahmed', bio: 'Payment gateway test kitchen',
  address: 'Maadi, Cairo', geo: {lat: 29.96, lng: 31.26, geohash: 'stq4s'},
  isVerified: true, verificationStatus: 'verified', dailyCapacity: 1000000,
  cutoffTime: '23:59', isTestData: true};
const dishes = [
  {id: 'stitch_zucchini', vendorId, vendorVerified: true, isAvailable: true,
    titleEn: 'Stuffed zucchini', titleAr: 'كوسة محشي', descEn: 'Kousa Mahshi',
    descAr: '', price: 95, photoUrl: 'assets/cart/stuffed_zucchini.jpg', isTestData: true},
  {id: 'stitch_rice_pudding', vendorId, vendorVerified: true, isAvailable: true,
    titleEn: 'Rice pudding', titleAr: 'أرز بلبن', descEn: 'Roz Bel Laban',
    descAr: '', price: 80, photoUrl: 'assets/cart/rice_pudding.jpg', allergens: ['dairy', 'nuts'], isTestData: true},
];
function value(item) {
  if (typeof item === 'string') return {stringValue: item};
  if (typeof item === 'boolean') return {booleanValue: item};
  if (typeof item === 'number') return Number.isInteger(item) ? {integerValue: String(item)} : {doubleValue: item};
  if (Array.isArray(item)) return {arrayValue: {values: item.map(value)}};
  return {mapValue: {fields: fields(item)}};
}
function fields(data) { return Object.fromEntries(Object.entries(data).map(([key, item]) => [key, value(item)])); }
async function main() {
  const options = {project, nonInteractive: true};
  auth.setActiveAccount(options, auth.getGlobalDefaultAccount());
  await requireAuth(options);
  const identity = new Client({urlPrefix: 'https://identitytoolkit.googleapis.com', auth: true});
  const existing = await identity.post(`/v1/projects/${project}/accounts:lookup`, {localId: [vendorId]},
    {queryParams: {fields: 'users(localId,displayName)'}});
  if (!(existing.body.users ?? []).length) {
    await identity.post(`/v1/projects/${project}/accounts`, {localId: vendorId, displayName: 'Om Ahmed (test cook)'},
      {queryParams: {fields: 'localId'}});
  }
  const db = new Client({urlPrefix: 'https://firestore.googleapis.com', auth: true});
  const root = `projects/${project}/databases/(default)/documents`;
  const docs = [
    [`users/${vendorId}`, {uid: vendorId, name: 'Om Ahmed', role: 'cook', phone: '+201000000001', language: 'en', isAdmin: false, isTestData: true}],
    [`vendors/${vendorId}`, vendor], ...dishes.map(dish => [`dishes/${dish.id}`, dish]),
  ];
  const writes = [];
  for (const [relative, data] of docs) {
    let current;
    try { current = (await db.get(`/v1/${root}/${relative}`)).body; }
    catch (error) { if (error.status !== 404 && error.context?.response?.statusCode !== 404) throw error; }
    if (current) {
      if (current.fields.isTestData?.booleanValue !== true) {
        // Do not overwrite a manually-created account, kitchen, or dish.
        for (const [key, expected] of Object.entries(data)) {
          if (key === 'isTestData' || key === 'bio' || key === 'descAr') continue;
          assert.deepEqual(current.fields[key], value(expected), `Existing ${relative}.${key} differs; not overwriting it.`);
        }
      }
      continue;
    }
    writes.push({update: {name: `${root}/${relative}`, fields: fields(data)}, currentDocument: {exists: false}});
  }
  if (writes.length) await db.post(`/v1/projects/${project}/databases/(default)/documents:commit`, {writes});
  const savedVendor = (await db.get(`/v1/${root}/vendors/${vendorId}`)).body.fields;
  assert.equal(savedVendor.isVerified.booleanValue, true);
  assert.equal(savedVendor.verificationStatus.stringValue, 'verified');
  for (const dish of dishes) {
    const saved = (await db.get(`/v1/${root}/dishes/${dish.id}`)).body.fields;
    assert.equal(saved.vendorId.stringValue, vendorId);
    assert.equal(Number(saved.price.integerValue ?? saved.price.doubleValue), dish.price);
    assert.equal(saved.isAvailable.booleanValue, true);
  }
  console.log(JSON.stringify({project, vendorUid: vendorId, dishes: dishes.map(d => d.id), createdDocuments: writes.length, verified: true}));
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
