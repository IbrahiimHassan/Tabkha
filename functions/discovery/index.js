'use strict';

// Aly's Cloud Functions (codebase "discovery"). See README.md.

const admin = require('firebase-admin');
const { setGlobalOptions } = require('firebase-functions/v2');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineString } = require('firebase-functions/params');

const { createGemini } = require('./src/gemini');
const { handleReviewCreated } = require('./src/summarizeReviews');
const { getRecommendations } = require('./src/getRecommendations');

admin.initializeApp();
setGlobalOptions({ region: 'europe-west1', maxInstances: 5 });

// Model and Vertex region can be changed without code: set GEMINI_MODEL or
// GEMINI_LOCATION in functions/discovery/.env.tabkha-9f4cd and redeploy.
// GEMINI_API_KEY (optional) goes in the same gitignored file.
const geminiModel = defineString('GEMINI_MODEL', { default: 'gemini-3.1-flash-lite' });
const geminiLocation = defineString('GEMINI_LOCATION', { default: 'global' });

function geminiClient() {
  return createGemini({
    apiKey: process.env.GEMINI_API_KEY || '',
    project: process.env.GCLOUD_PROJECT,
    location: geminiLocation.value(),
    model: geminiModel.value(),
  });
}

// AL-11: keep vendorStats ratings current on every review, and regenerate the
// AI review summary every 5 reviews.
exports.summarizeReviews = onDocumentCreated(
  { document: 'reviews/{orderId}', timeoutSeconds: 120, memory: '512MiB' },
  async (event) => {
    if (!event.data) return null;
    return handleReviewCreated(
      { db: admin.firestore(), gemini: geminiClient(), now: new Date() },
      event.params.orderId,
      event.data.data(),
    );
  },
);

const KNOWN_CODES = ['unauthenticated', 'invalid-argument', 'permission-denied', 'resource-exhausted'];

// AL-10: For You. Signed-in customers send { lat, lng }; the ranking is
// cached in recommendations/{uid}, which the app's For You row reads.
exports.getRecommendations = onCall({ timeoutSeconds: 60, memory: '512MiB' }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    const result = await getRecommendations(
      { db: admin.firestore(), gemini: geminiClient(), now: new Date() },
      request.auth.uid,
      request.data,
    );
    return { source: result.source, count: result.ranking.length };
  } catch (e) {
    if (e && KNOWN_CODES.includes(e.code)) throw new HttpsError(e.code, e.message);
    console.error('getRecommendations failed', e?.message ?? e);
    throw new HttpsError('internal', 'Could not update recommendations.');
  }
});
