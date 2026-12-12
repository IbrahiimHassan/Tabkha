'use strict';
/*
 * Backend end-to-end test against the REAL Firebase project (tabkha-9f4cd).
 *
 * It signs up throwaway "e2e-*" accounts through the same public API the app
 * uses, walks the whole product through the live Cloud Functions, Firestore
 * rules and Storage rules, then deletes everything it created.
 *
 * Run:   node tool/e2e_backend.cjs
 * Needs: `firebase login` done once (an admin token is used only for setup,
 *        for reading results, and for cleanup; never for the steps under test).
 * Cost:  one Gemini call, a few function invocations. No real payments.
 */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { execSync } = require('child_process');

const PROJECT = 'tabkha-9f4cd';
const REGION = 'europe-west1';
const BUCKET = 'tabkha-9f4cd.firebasestorage.app';
const FS = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const API_KEY = /apiKey:\s*'([^']+)'/.exec(
  fs.readFileSync(path.join(__dirname, '..', 'lib', 'firebase_options.dart'), 'utf8'))[1];
const RUN = Date.now().toString(36);
const PASSWORD = crypto.randomBytes(12).toString('base64url') + 'aA1!';
// 1x1 PNG, the same placeholder used when the Gemini hookup was verified.
const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==', 'base64');

const results = [];
function check(name, ok, detail = '') {
  results.push({ name, ok });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${ok || !detail ? '' : '  -> ' + detail}`);
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function waitFor(fn, ms = 90000, step = 3000) {
  const end = Date.now() + ms;
  for (;;) {
    const v = await fn();
    if (v) return v;
    if (Date.now() > end) return null;
    await sleep(step);
  }
}

// ---------- Firestore value encoding ----------
function enc(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  if (typeof v === 'string') return { stringValue: v };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(enc) } };
  return { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, enc(x)])) } };
}
function dec(v) {
  if ('nullValue' in v) return null;
  if ('booleanValue' in v) return v.booleanValue;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return v.doubleValue;
  if ('stringValue' in v) return v.stringValue;
  if ('timestampValue' in v) return new Date(v.timestampValue);
  if ('arrayValue' in v) return (v.arrayValue.values || []).map(dec);
  if ('mapValue' in v) return Object.fromEntries(Object.entries(v.mapValue.fields || {}).map(([k, x]) => [k, dec(x)]));
  return undefined;
}
const decDoc = (d) => (d && d.fields ? Object.fromEntries(Object.entries(d.fields).map(([k, x]) => [k, dec(x)])) : {});

async function http(url, { method = 'GET', token, scheme = 'Bearer', body, headers = {} } = {}) {
  const h = { ...headers };
  if (token) h.Authorization = `${scheme} ${token}`;
  let payload = body;
  if (body && !Buffer.isBuffer(body) && typeof body === 'object') {
    payload = JSON.stringify(body);
    h['Content-Type'] = 'application/json';
  }
  let res;
  for (let attempt = 0; ; attempt++) {
    try { res = await fetch(url, { method, headers: h, body: payload }); break; } catch (e) {
      if (attempt >= 2) throw e; // a dropped connection is retried, a real answer never is
      await sleep(1500);
    }
  }
  const buf = Buffer.from(await res.arrayBuffer());
  let json = null;
  try { json = JSON.parse(buf.toString('utf8')); } catch (_) { /* not json */ }
  return { status: res.status, json, buf };
}

// Firestore REST: the token decides whether the security rules apply.
const fsGet = (t, p) => http(`${FS}/${p}`, { token: t }).then((r) => ({ ...r, data: r.json && r.json.fields ? decDoc(r.json) : null }));
const fsCreate = (t, col, id, obj) =>
  http(`${FS}/${col}?documentId=${encodeURIComponent(id)}`, { method: 'POST', token: t, body: { fields: encDoc(obj) } });
function encDoc(obj) { return Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, enc(v)])); }
const fsPatch = (t, p, obj) =>
  http(`${FS}/${p}?${Object.keys(obj).map((k) => `updateMask.fieldPaths=${encodeURIComponent(k)}`).join('&')}`,
    { method: 'PATCH', token: t, body: { fields: encDoc(obj) } });
const fsDelete = (t, p) => http(`${FS}/${p}`, { method: 'DELETE', token: t });
async function fsQuery(t, q) {
  const r = await http(`${FS}:runQuery`, { method: 'POST', token: t, body: { structuredQuery: q } });
  const rows = Array.isArray(r.json) ? r.json.filter((x) => x.document).map((x) => x.document) : [];
  return { status: r.status, rows, raw: r.json, message: r.json && r.json.error ? r.json.error.message : (Array.isArray(r.json) && r.json[0] && r.json[0].error ? r.json[0].error.message : '') };
}
const eq = (field, value) => ({ fieldFilter: { field: { fieldPath: field }, op: 'EQUAL', value: enc(value) } });

// ---------- Firebase Auth + callables ----------
async function signUp(label) {
  const email = `e2e-${label}-${RUN}@example.com`;
  const r = await http(`https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${API_KEY}`,
    { method: 'POST', body: { email, password: PASSWORD, returnSecureToken: true } });
  if (!r.json || !r.json.idToken) throw new Error(`signUp ${label} failed: ${r.status} ${r.json && r.json.error && r.json.error.message}`);
  return { label, uid: r.json.localId, token: r.json.idToken };
}
async function call(name, token, data) {
  const r = await http(`https://${REGION}-${PROJECT}.cloudfunctions.net/${name}`,
    { method: 'POST', token, body: { data } });
  if (r.json && r.json.error) return { ok: false, code: String(r.json.error.status || '').toLowerCase(), message: r.json.error.message };
  if (r.json && 'result' in r.json) return { ok: true, result: r.json.result };
  return { ok: false, code: `http-${r.status}`, message: r.buf.toString('utf8').slice(0, 200) };
}
const denied = (r) => r.status === 403;

// ---------- admin token (setup / read-back / cleanup only) ----------
async function adminToken() {
  const root = path.join(execSync('npm root -g').toString().trim(), 'firebase-tools', 'lib');
  const auth = require(path.join(root, 'auth'));
  const acct = auth.getGlobalDefaultAccount();
  if (!acct) throw new Error('Run `firebase login` first.');
  const t = await auth.getAccessToken(acct.tokens.refresh_token, ['https://www.googleapis.com/auth/cloud-platform']);
  return t.access_token;
}

async function main() {
  const admin = await adminToken();
  const created = []; // [collection, id] pairs for cleanup
  const users = [];
  const track = (col, id) => created.push([col, id]);
  let cookObjects = [];

  try {
    console.log(`\n== E2E run ${RUN} against ${PROJECT} ==\n`);

    // ---- 1. accounts ----
    const cook = await signUp('cook'); users.push(cook);
    const cook2 = await signUp('cook2'); users.push(cook2);
    const cust = await signUp('customer'); users.push(cust);
    const adm = await signUp('admin'); users.push(adm);
    check('IB-1 sign-up works for 4 throwaway accounts', users.every((u) => u.uid && u.token));

    // ---- 2. registration + rules ----
    let r = await fsCreate(cust.token, 'users', cust.uid, { uid: cust.uid, role: 'customer', name: 'E2E Customer', phone: '', photoUrl: null, language: 'en', isAdmin: true });
    check('IB-4 cannot self-register as admin', denied(r), `status ${r.status}`);
    r = await fsCreate(cust.token, 'users', cust.uid, { uid: cust.uid, role: 'customer', name: 'E2E Customer', phone: '', photoUrl: null, language: 'en', isAdmin: false });
    check('IB-1 customer profile created', r.status === 200, `status ${r.status}`); track('users', cust.uid);
    r = await fsCreate(cook.token, 'users', cook.uid, { uid: cook.uid, role: 'cook', name: 'E2E Cook', phone: '', photoUrl: null, language: 'en', isAdmin: false });
    check('IB-1 cook profile created', r.status === 200); track('users', cook.uid);
    await fsCreate(cook2.token, 'users', cook2.uid, { uid: cook2.uid, role: 'cook', name: 'E2E Cook Two', phone: '', photoUrl: null, language: 'ar', isAdmin: false }); track('users', cook2.uid);
    // The admin account can only be made by someone with server access (the rules forbid self-made admins).
    await fsCreate(admin, 'users', adm.uid, { uid: adm.uid, role: 'customer', name: 'E2E Admin', phone: '', photoUrl: null, language: 'en', isAdmin: true }); track('users', adm.uid);

    r = await fsPatch(cook.token, `users/${cook.uid}`, { role: 'customer' });
    check('IB-4 role is immutable', denied(r), `status ${r.status}`);
    r = await fsPatch(cook.token, `users/${cook.uid}`, { isAdmin: true });
    check('IB-4 cannot grant yourself admin', denied(r), `status ${r.status}`);
    r = await fsGet(cook.token, `users/${cust.uid}`);
    check('IB-4 cannot read another user profile', denied(r), `status ${r.status}`);

    // ---- 3. cook onboarding ----
    const vendorBase = (uid, name) => ({
      uid, kitchenName: name, bio: 'e2e test kitchen', address: '1 Test St, Cairo',
      geo: { lat: 30.0444, lng: 31.2357, geohash: 'sv8wrrh' }, verificationStatus: 'pending', isVerified: false,
      rejectionReason: null, dailyCapacity: 10, cutoffTime: '23:59', idPhotoPath: null, kitchenPhotoUrls: [], hygienePledge: true,
    });
    r = await fsCreate(cook.token, 'vendors', cook.uid, { ...vendorBase(cook.uid, 'E2E Kitchen'), isVerified: true });
    check('IB-9 a cook cannot create an already-verified kitchen', denied(r), `status ${r.status}`);
    r = await fsCreate(cook.token, 'vendors', cook.uid, vendorBase(cook.uid, 'E2E Kitchen'));
    check('IB-9 kitchen created as pending', r.status === 200, `status ${r.status} ${JSON.stringify(r.json).slice(0, 150)}`); track('vendors', cook.uid);
    await fsCreate(cook2.token, 'vendors', cook2.uid, vendorBase(cook2.uid, 'E2E Kitchen Two')); track('vendors', cook2.uid);
    r = await fsPatch(cook.token, `vendors/${cook.uid}`, { isVerified: true, verificationStatus: 'verified' });
    check('IB-4 a cook cannot verify herself', denied(r), `status ${r.status}`);

    // Storage: ID photo is private, kitchen photo public to signed-in users.
    const idPath = `vendors/${cook.uid}/private/e2e-id.png`;
    const up = (u, p) => http(`https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o?name=${encodeURIComponent(p)}`,
      { method: 'POST', token: u.token, scheme: 'Firebase', body: PNG, headers: { 'Content-Type': 'image/png' } });
    r = await up(cook, idPath);
    check('IB-9 cook uploads her ID photo to Storage', r.status === 200, `status ${r.status}`);
    cookObjects.push(idPath);
    const dl = (u, p) => http(`https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o/${encodeURIComponent(p)}?alt=media`, { token: u.token, scheme: 'Firebase' });
    check('IB-4 owner can read the private ID photo', (await dl(cook, idPath)).status === 200);
    check('IB-4 another user cannot read the private ID photo', (await dl(cust, idPath)).status === 403);
    r = await up(cust, `dishes/${cook.uid}/e2e-evil.png`);
    check('IB-4 a customer cannot upload into a cook folder', r.status === 403, `status ${r.status}`);
    const rBad = await http(`https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o?name=${encodeURIComponent(`dishes/${cook.uid}/e2e-bad.txt`)}`,
      { method: 'POST', token: cook.token, scheme: 'Firebase', body: Buffer.from('not an image'), headers: { 'Content-Type': 'text/plain' } });
    check('IB-4 non-image uploads are refused', rBad.status === 403, `status ${rBad.status}`);

    // IB-8 profile photo: any signed-in user, in their own folder, readable by them only.
    const profPath = `users/${cust.uid}/profile.jpg`;
    r = await up(cust, profPath); cookObjects.push(profPath);
    check('IB-8 a customer uploads her profile photo', r.status === 200, `status ${r.status} (needs the updated storage.rules deployed)`);
    check('IB-8 she can read it back', (await dl(cust, profPath)).status === 200);
    check('IB-8 nobody else can read it', (await dl(cook, profPath)).status === 403);
    check('IB-8 nobody can write into her photo folder', (await up(cook, `users/${cust.uid}/evil.jpg`)).status === 403);

    // ---- 4. verification gate + admin ----
    let g = await call('generateListing', cook.token, { imageBase64: PNG.toString('base64'), text: 'koshary' });
    check('IB-10 a pending cook cannot generate listings', !g.ok && g.code === 'permission_denied', JSON.stringify(g));
    g = await call('generateListing', undefined, { text: 'x' });
    check('IB-10 signed-out callers are refused', !g.ok && g.code === 'unauthenticated', JSON.stringify(g));
    r = await fsPatch(cook.token, `vendors/${cook.uid}`, { verificationStatus: 'verified' });
    check('AL-2 a non-admin cannot approve', denied(r));
    r = await fsPatch(adm.token, `vendors/${cook.uid}`, { verificationStatus: 'verified', isVerified: true, rejectionReason: null });
    check('AL-2 admin approves the cook', r.status === 200, `status ${r.status} ${JSON.stringify(r.json).slice(0, 150)}`);

    // ---- 5. Snap & Speak with real Gemini ----
    g = await call('generateListing', cook.token, {
      imageBase64: PNG.toString('base64'), imageMime: 'image/png', labels: ['Food', 'Dish'],
      text: 'Homemade koshary, enough for 3 people, about 90 pounds. Contains gluten.',
    });
    const draft = g.ok ? g.result : null;
    check('IB-10 verified cook gets an AI draft from Gemini', !!(draft && draft.price > 0 && (draft.titleEn || draft.titleAr)), JSON.stringify(g).slice(0, 300));
    const photoPath = `dishes/${cook.uid}/e2e-dish.png`;
    r = await up(cook, photoPath); cookObjects.push(photoPath);
    check('IB-11 dish photo uploads to Storage', r.status === 200, `status ${r.status}`);
    const token = r.json && r.json.downloadTokens;
    const photoUrl = `https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o/${encodeURIComponent(photoPath)}?alt=media&token=${token}`;
    let pub = await call('publishDish', cook.token, { ...(draft || { titleEn: 'E2E Koshary', titleAr: 'كشري', descEn: 'x', descAr: 'x', price: 90, servings: 3, tags: [], allergens: [] }), photoUrl });
    check('IB-10 publishDish creates the dish', pub.ok && pub.result && pub.result.id, JSON.stringify(pub));
    const dishId = pub.ok ? pub.result.id : null;
    if (dishId) track('dishes', dishId);
    pub = await call('publishDish', cook.token, { ...(draft || {}), photoUrl: `https://x/dishes/${cook2.uid}/steal.png` });
    check('IB-10 a photo from someone else’s folder is refused', !pub.ok && pub.code === 'invalid_argument', JSON.stringify(pub));
    pub = await call('publishDish', cust.token, { titleEn: 'x', price: 5, servings: 1 });
    check('IB-10 a customer cannot publish a dish', !pub.ok && pub.code === 'permission_denied', JSON.stringify(pub));
    r = await fsCreate(cook.token, 'dishes', 'e2e-direct', { id: 'e2e-direct', vendorId: cook.uid, vendorVerified: true, titleEn: 'x', price: 1, isAvailable: true });
    check('IB-4 clients cannot create dishes directly', denied(r), `status ${r.status}`);
    r = await fsGet(cook.token, `llmUsage/${cook.uid}_x`);
    check('IB-4 usage counters are server-only', denied(r), `status ${r.status}`);

    const dish = dishId ? (await fsGet(cust.token, `dishes/${dishId}`)).data : null;
    check('IB-5 the dish is public to signed-in customers and server-stamped',
      !!dish && dish.vendorId === cook.uid && dish.vendorVerified === true && dish.isAvailable === true, JSON.stringify(dish));
    r = await fsPatch(cook.token, `dishes/${dishId}`, { isAvailable: false });
    check('IB-5 cook toggles availability', r.status === 200, `status ${r.status}`);
    r = await fsPatch(cook.token, `dishes/${dishId}`, { isAvailable: true });
    r = await fsPatch(cook.token, `dishes/${dishId}`, { vendorVerified: false });
    check('IB-4 a cook cannot flip vendorVerified on her own dish', denied(r), `status ${r.status}`);
    r = await fsPatch(cook2.token, `dishes/${dishId}`, { price: 1 });
    check('IB-4 another cook cannot edit the dish', denied(r), `status ${r.status}`);

    // ---- 6. IB-12 trigger: suspend / reinstate syncs dishes ----
    await fsPatch(adm.token, `vendors/${cook.uid}`, { verificationStatus: 'suspended', isVerified: false });
    const flippedOff = await waitFor(async () => (await fsGet(admin, `dishes/${dishId}`)).data.vendorVerified === false);
    check('IB-12 suspending a cook hides her dishes (trigger)', !!flippedOff);
    let q = await call('quoteCheckout', cust.token, { vendorId: cook.uid, items: [{ dishId, quantity: 1 }], deliveryMethod: 'pickup' });
    check('IS-3 a suspended kitchen cannot take orders', !q.ok && q.code === 'failed_precondition', JSON.stringify(q));
    await fsPatch(adm.token, `vendors/${cook.uid}`, { verificationStatus: 'verified', isVerified: true });
    const flippedOn = await waitFor(async () => (await fsGet(admin, `dishes/${dishId}`)).data.vendorVerified === true);
    check('IB-12 reinstating restores her dishes (trigger)', !!flippedOn);

    // ---- 7. checkout and order lifecycle ----
    q = await call('quoteCheckout', cust.token, { vendorId: cook.uid, items: [{ dishId, quantity: 2 }], deliveryMethod: 'pickup' });
    check('IS-3 customer gets a server-priced quote', q.ok && q.result.quoteId && q.result.totalCents > 0, JSON.stringify(q).slice(0, 300));
    if (q.ok) track('checkoutQuotes', q.result.quoteId);
    const unit = dish ? Math.round(dish.price * 100) : 0;
    check('IS-3 quote math: subtotal = price x 2, 10% commission', q.ok && q.result.subtotalCents === unit * 2 && q.result.commissionCents === Math.round(unit * 2 * 0.1), JSON.stringify(q.result || {}).slice(0, 200));
    const qBig = await call('quoteCheckout', cust.token, { vendorId: cook.uid, items: [{ dishId, quantity: 11 }], deliveryMethod: 'pickup' });
    check('IS-3 daily capacity is enforced', !qBig.ok && qBig.code === 'resource_exhausted', JSON.stringify(qBig));
    const qDel = await call('quoteCheckout', cust.token, { vendorId: cook.uid, items: [{ dishId, quantity: 1 }], deliveryMethod: 'delivery', address: { street: '12 Test Street, Cairo', details: '' } });
    check('IS-3 delivery adds the delivery fee', qDel.ok && qDel.result.deliveryFeeCents === 1500, JSON.stringify(qDel).slice(0, 200));
    if (qDel.ok) track('checkoutQuotes', qDel.result.quoteId);
    const qCook = await call('quoteCheckout', cook.token, { vendorId: cook.uid, items: [{ dishId, quantity: 1 }], deliveryMethod: 'pickup' });
    check('IS-3 a cook cannot check out', !qCook.ok && qCook.code === 'permission_denied', JSON.stringify(qCook));

    const placed = q.ok ? await call('placeCashOrder', cust.token, { quoteId: q.result.quoteId }) : { ok: false };
    check('IS-4 cash order is placed', placed.ok && placed.result.status === 'placed', JSON.stringify(placed));
    const orderId = placed.ok ? placed.result.orderId : null;
    if (orderId) { track('orders', orderId); track('checkoutDetails', orderId); track('ledger', orderId); track('reviews', orderId); }
    const again = orderId ? await call('placeCashOrder', cust.token, { quoteId: q.result.quoteId }) : { ok: false };
    check('IS-4 placing the same quote twice is idempotent', again.ok && again.result.orderId === orderId, JSON.stringify(again));
    track('checkoutCapacity', `${cook.uid}_${new Date().toLocaleDateString('en-CA', { timeZone: 'Africa/Cairo' })}`);

    const order = orderId ? (await fsGet(cust.token, `orders/${orderId}`)).data : null;
    check('IS-4 the customer reads her order (status placed, history written)', !!order && order.status === 'placed' && order.statusHistory.length === 1 && order.customerId === cust.uid, JSON.stringify(order).slice(0, 200));
    check('IS-5 the cook reads the order of her kitchen', orderId && (await fsGet(cook.token, `orders/${orderId}`)).status === 200);
    check('IS-5 another cook cannot read it', orderId && denied(await fsGet(cook2.token, `orders/${orderId}`)));
    r = await fsCreate(cust.token, 'orders', 'e2e-direct', { id: 'e2e-direct', customerId: cust.uid, vendorId: cook.uid, status: 'placed' });
    check('IS-4 clients cannot write orders directly', denied(r), `status ${r.status}`);
    r = orderId ? await fsPatch(cust.token, `orders/${orderId}`, { status: 'delivered' }) : { status: 0 };
    check('IS-10 a client cannot change order status in Firestore', denied(r), `status ${r.status}`);

    const step = (token, status, expectedStatus) => call('updateOrderStatus', token, { orderId, status, expectedStatus });
    let s = await step(cust.token, 'accepted', 'placed');
    check('IS-10 a customer cannot accept her own order', !s.ok && s.code === 'permission_denied', JSON.stringify(s));
    s = await step(cook2.token, 'accepted', 'placed');
    check('IS-10 another cook cannot manage the order', !s.ok && s.code === 'permission_denied', JSON.stringify(s));
    s = await step(cook.token, 'ready', 'placed');
    check('IS-10 skipping steps is refused', !s.ok && s.code === 'failed_precondition', JSON.stringify(s));
    for (const [to, from] of [['accepted', 'placed'], ['preparing', 'accepted'], ['ready', 'preparing'], ['picked_up', 'ready'], ['delivered', 'picked_up']]) {
      s = await step(cook.token, to, from);
      check(`IS-5 cook moves order ${from} -> ${to}`, s.ok && s.result.status === to, JSON.stringify(s));
    }
    s = await step(cook.token, 'delivered', 'picked_up');
    check('IS-10 retrying a finished step is safe', s.ok, JSON.stringify(s));
    const ledger = await waitFor(async () => { const l = await fsGet(admin, `ledger/${orderId}`); return l.data; });
    check('IS-12 delivery writes one ledger entry (trigger): net = 90%', !!ledger && ledger.vendorId === cook.uid && Math.abs(ledger.net - ledger.gross * 0.9) < 0.011, JSON.stringify(ledger));
    check('IS-9 the cook reads her ledger', !!ledger && (await fsGet(cook.token, `ledger/${orderId}`)).status === 200);
    check('IS-9 the customer cannot read the ledger', !!ledger && denied(await fsGet(cust.token, `ledger/${orderId}`)));

    // cancel path with a second order
    const q2 = await call('quoteCheckout', cust.token, { vendorId: cook.uid, items: [{ dishId, quantity: 1 }], deliveryMethod: 'pickup' });
    if (q2.ok) track('checkoutQuotes', q2.result.quoteId);
    const p2 = q2.ok ? await call('placeCashOrder', cust.token, { quoteId: q2.result.quoteId }) : { ok: false };
    const order2 = p2.ok ? p2.result.orderId : null;
    if (order2) { track('orders', order2); track('checkoutDetails', order2); track('reviews', order2); }
    const review2 = (customerId) => ({ id: order2, orderId: order2, customerId, vendorId: cook.uid, rating: 5, comment: 'too early' });
    // ---- 8. reviews ----
    const commit = (t, id, doc) => http(`${FS}:commit`, {
      method: 'POST', token: t, body: { writes: [{ update: { name: `projects/${PROJECT}/databases/(default)/documents/reviews/${id}`, fields: encDoc(doc) },
        updateTransforms: [{ fieldPath: 'createdAt', setToServerValue: 'REQUEST_TIME' }], currentDocument: { exists: false } }] },
    });
    r = order2 ? await commit(cust.token, order2, review2(cust.uid)) : { status: 0 };
    check('AL-8 cannot review an order that is not delivered yet', denied(r), `status ${r.status}`);
    s = order2 ? await call('updateOrderStatus', cust.token, { orderId: order2, status: 'cancelled', expectedStatus: 'placed' }) : { ok: false };
    check('IS-7 customer cancels a placed order', s.ok && s.result.status === 'cancelled', JSON.stringify(s));
    r = await commit(cust.token, orderId, { id: orderId, orderId, customerId: cust.uid, vendorId: cook.uid, rating: 5, comment: 'Great e2e food', customerName: 'E2E' });
    check('AL-8 customer reviews her delivered order once', r.status === 200, `status ${r.status} ${JSON.stringify(r.json).slice(0, 200)}`);
    r = await commit(cust.token, orderId, { id: orderId, orderId, customerId: cust.uid, vendorId: cook.uid, rating: 1, customerName: 'E2E' });
    check('AL-8 a second review of the same order is refused', r.status !== 200, `status ${r.status}`);
    r = await commit(cook.token, orderId, { id: orderId, orderId, customerId: cook.uid, vendorId: cook.uid, rating: 5 });
    check('AL-8 a cook cannot review (or review her own order)', r.status !== 200, `status ${r.status}`);
    check('AL-6 reviews are readable by signed-in users', (await fsGet(cook2.token, `reviews/${orderId}`)).status === 200);

    // ---- 8b. discovery functions (Aly): review trigger + For You ----
    track('vendorStats', cook.uid); track('recommendations', cust.uid);
    const stats = await waitFor(async () => { const v = await fsGet(admin, `vendorStats/${cook.uid}`); return v.data && v.data.ratingCount >= 1 ? v.data : null; }, 60000);
    check('AL-11 a review updates the cook’s rating stats (trigger)', !!stats && stats.ratingCount === 1 && stats.ratingAvg === 5, JSON.stringify(stats));
    track('vendorStats/' + cook.uid + '/counted', orderId);
    const rec = await call('getRecommendations', cust.token, { lat: 30.0444, lng: 31.2357 });
    check('AL-10 For You: customer with an order gets recommendations', rec.ok && rec.result.count >= 1, JSON.stringify(rec));
    if (rec.ok) console.log(`      (ranking source: ${rec.result.source}, ${rec.result.count} dishes)`);
    const recDoc = (await fsGet(cust.token, `recommendations/${cust.uid}`)).data;
    check('AL-10 the ranking is cached in recommendations/{uid} and readable by its owner', !!recDoc, JSON.stringify(recDoc).slice(0, 150));
    const recBad = await call('getRecommendations', cust.token, { lat: 'x' });
    check('AL-10 a bad location is refused', !recBad.ok && recBad.code === 'invalid_argument', JSON.stringify(recBad));
    check('AL-10 signed-out callers are refused', (await call('getRecommendations', undefined, { lat: 1, lng: 1 })).code === 'unauthenticated');

    // ---- 9. IB-6 / resubmit ----
    await fsPatch(adm.token, `vendors/${cook2.uid}`, { verificationStatus: 'rejected', rejectionReason: 'ID photo is blurry' });
    let rs = await call('resubmitApplication', cook.token, {});
    check('IB-6 a verified cook cannot resubmit', !rs.ok, JSON.stringify(rs));
    r = await fsPatch(cook2.token, `vendors/${cook2.uid}`, { bio: 'fixed, with a clear ID photo' });
    check('IB-6 a rejected cook can edit her application', r.status === 200, `status ${r.status}`);
    rs = await call('resubmitApplication', cook2.token, {});
    const v2 = (await fsGet(admin, `vendors/${cook2.uid}`)).data;
    check('IB-6 resubmit moves rejected -> pending and clears the reason', rs.ok && v2.verificationStatus === 'pending' && v2.rejectionReason === null, JSON.stringify({ rs, v2: v2 && v2.verificationStatus }));
    rs = await call('resubmitApplication', cook2.token, {});
    check('IB-6 a pending application cannot be resubmitted again', !rs.ok, JSON.stringify(rs));

    const insightQ = await fsQuery(cook.token, { from: [{ collectionId: 'insights' }], where: eq('vendorId', cook.uid) });
    check('IS-14 insights are private to Premium cooks (a free cook is refused)', insightQ.status === 403, `status ${insightQ.status}`);

    // ---- 10. queries that need composite indexes (AL-4/5/6, IS-5/9, IS-14) ----
    const idx = [
      ['AL-4 nearby verified cooks (isVerified + geohash)', cust.token, { from: [{ collectionId: 'vendors' }], where: { compositeFilter: { op: 'AND', filters: [eq('isVerified', true), { fieldFilter: { field: { fieldPath: 'geo.geohash' }, op: 'GREATER_THAN_OR_EQUAL', value: enc('sv8') } }] }, }, orderBy: [{ field: { fieldPath: 'geo.geohash' }, direction: 'ASCENDING' }] }],
      ['AL-6 a cook’s reviews, newest first (vendorId + createdAt)', cust.token, { from: [{ collectionId: 'reviews' }], where: eq('vendorId', cook.uid), orderBy: [{ field: { fieldPath: 'createdAt' }, direction: 'DESCENDING' }] }],
      ['IS-5 a cook’s orders, oldest first (vendorId + createdAt)', cook.token, { from: [{ collectionId: 'orders' }], where: eq('vendorId', cook.uid), orderBy: [{ field: { fieldPath: 'createdAt' }, direction: 'ASCENDING' }] }],
      ['IS-8 a customer’s orders (the app’s single-field query)', cust.token, { from: [{ collectionId: 'orders' }], where: eq('customerId', cust.uid) }],
      ['IS-14 weekly insights, newest first (vendorId + weekOf)', admin, { from: [{ collectionId: 'insights' }], where: eq('vendorId', cook.uid), orderBy: [{ field: { fieldPath: 'weekOf' }, direction: 'DESCENDING' }] }],
    ];
    for (const [name, tok, sq] of idx) {
      const res = await fsQuery(tok, sq);
      check(`INDEX ${name}`, res.status === 200 && !/index/i.test(res.message), `status ${res.status} ${res.message.slice(0, 160)}`);
    }
  } catch (e) {
    check('E2E run completed without an unexpected error', false, e.stack || String(e));
  } finally {
    console.log('\n== cleanup ==');
    let removed = 0;
    // everything that references the throwaway accounts, even if a step above failed midway
    for (const u of users) {
      for (const [col, field] of [['dishes', 'vendorId'], ['orders', 'vendorId'], ['orders', 'customerId'], ['ledger', 'vendorId'],
        ['checkoutQuotes', 'customerId'], ['checkoutDetails', 'customerId'], ['reviews', 'customerId'], ['reviews', 'vendorId'],
        ['checkoutCapacity', 'vendorId'], ['insights', 'vendorId'], ['subscriptions', 'vendorId']]) {
        const res = await fsQuery(admin, { from: [{ collectionId: col }], where: eq(field, u.uid) });
        for (const d of res.rows) {
          const id = d.name.split('/').pop();
          if ((await fsDelete(admin, `${col}/${id}`)).status === 200) removed++;
        }
      }
      // per-user server docs and notification events
      for (const p of [`vendors/${u.uid}`, `users/${u.uid}`]) if ((await fsDelete(admin, p)).status === 200) removed++;
      const usage = await http(`${FS}/llmUsage`, { token: admin });
      for (const d of (usage.json && usage.json.documents) || []) {
        if (d.name.includes(`/${u.uid}_`)) { await fsDelete(admin, `llmUsage/${d.name.split('/').pop()}`); removed++; }
      }
    }
    for (const [col, id] of created.slice().reverse()) { if ((await fsDelete(admin, `${col}/${id}`)).status === 200) removed++; }
    for (const p of cookObjects) {
      await http(`https://storage.googleapis.com/storage/v1/b/${BUCKET}/o/${encodeURIComponent(p)}`, { method: 'DELETE', token: admin });
    }
    for (const u of users) {
      await http(`https://identitytoolkit.googleapis.com/v1/accounts:delete?key=${API_KEY}`, { method: 'POST', body: { idToken: u.token } });
    }
    console.log(`removed ${removed} Firestore documents, ${cookObjects.length} Storage files and ${users.length} accounts`);
    // verify nothing is left
    const left = [];
    for (const u of users) {
      if ((await fsGet(admin, `users/${u.uid}`)).data) left.push(`users/${u.uid}`);
      if ((await fsGet(admin, `vendors/${u.uid}`)).data) left.push(`vendors/${u.uid}`);
    }
    check('cleanup left no test data behind', left.length === 0, left.join(', '));
  }

  const failed = results.filter((x) => !x.ok);
  console.log(`\n${results.length - failed.length}/${results.length} checks passed`);
  if (failed.length) { console.log('Failed:\n - ' + failed.map((x) => x.name).join('\n - ')); process.exitCode = 1; }
}

main().catch((e) => { console.error(e); process.exit(1); });
