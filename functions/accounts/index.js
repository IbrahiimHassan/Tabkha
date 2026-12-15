'use strict';

const admin = require('firebase-admin');
const { setGlobalOptions } = require('firebase-functions/v2');
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineString, defineSecret } = require('firebase-functions/params');

const { handleVendorChange, resubmitApplication } = require('./src/vendorStatus');
const { generateListing } = require('./src/generateListing');
const { publishDish } = require('./src/publishDish');
const { checkPromo } = require('./src/checkPromo');
const { getOrderContact } = require('./src/orderContact');
const { createGemini } = require('./src/gemini');
const { DEFAULT_DAILY_CAP } = require('./src/usage');

admin.initializeApp();
setGlobalOptions({ region: 'europe-west1', maxInstances: 5 });

// IB-12: when an admin approves / rejects / suspends a cook, keep her dishes'
// vendorVerified in sync and notify her.
exports.onVendorStatusChange = onDocumentWritten('vendors/{uid}', async (event) => {
  const before = event.data.before.exists ? event.data.before.data() : null;
  const after = event.data.after.exists ? event.data.after.data() : null;
  return handleVendorChange(admin.firestore(), admin.messaging(), event.params.uid, before, after);
});

const KNOWN_CODES = [
  'invalid-argument',
  'permission-denied',
  'resource-exhausted',
  'unavailable',
  'internal',
  'not-found',
  'failed-precondition',
];

function toHttpsError(e) {
  if (e instanceof HttpsError) return e;
  if (e && KNOWN_CODES.includes(e.code)) return new HttpsError(e.code, e.message);
  console.error(e);
  return new HttpsError('internal', 'Something went wrong.');
}

// A rejected cook resubmits her (edited) application.
exports.resubmitApplication = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    return await resubmitApplication(admin.firestore(), request.auth.uid);
  } catch (e) {
    throw toHttpsError(e);
  }
});

// ---- IB-10: Snap & Speak ----------------------------------------------------
// Model, region and daily cap can be changed without code: set GEMINI_MODEL,
// GEMINI_LOCATION or LISTING_DAILY_CAP in functions/accounts/.env.tabkha-9f4cd and redeploy.
const geminiModel = defineString('GEMINI_MODEL', { default: 'gemini-3.1-flash-lite' });
const geminiLocation = defineString('GEMINI_LOCATION', { default: 'global' });
// Free Gemini Developer API key from Google AI Studio, kept in Secret Manager:
//   firebase functions:secrets:set GEMINI_API_KEY
const geminiKey = defineSecret('GEMINI_API_KEY');
const dailyCap = defineString('LISTING_DAILY_CAP', { default: String(DEFAULT_DAILY_CAP) });

exports.generateListing = onCall({ timeoutSeconds: 90, memory: '512MiB', secrets: [geminiKey] }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    const gemini = createGemini({
      apiKey: geminiKey.value() || '',
      project: process.env.GCLOUD_PROJECT,
      location: geminiLocation.value(),
      model: geminiModel.value(),
    });
    return await generateListing(
      { db: admin.firestore(), gemini, dailyCap: Number(dailyCap.value()) || DEFAULT_DAILY_CAP, now: new Date() },
      request.auth.uid,
      request.data,
    );
  } catch (e) {
    throw toHttpsError(e);
  }
});

// Creates the dish the cook reviewed (clients cannot create dishes directly).
exports.publishDish = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    return await publishDish(admin.firestore(), request.auth.uid, request.data);
  } catch (e) {
    throw toHttpsError(e);
  }
});

// The cart's promo box: tells a signed-in customer whether a code is valid and
// its percent. (Customers cannot read promoCodes directly.)
exports.checkPromoCode = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    return await checkPromo(admin.firestore(), request.data && request.data.code);
  } catch (e) {
    throw toHttpsError(e);
  }
});

// The cook's phone number for the customer of an order the cook has accepted.
exports.getOrderContact = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    return await getOrderContact(admin.firestore(), request.auth.uid, request.data);
  } catch (e) {
    throw toHttpsError(e);
  }
});
