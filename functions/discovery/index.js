'use strict';

// Aly's Cloud Functions (codebase "discovery"). See README.md.

const admin = require('firebase-admin');
const { setGlobalOptions } = require('firebase-functions/v2');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { defineString } = require('firebase-functions/params');

const { createGemini } = require('./src/gemini');
const { handleReviewCreated } = require('./src/summarizeReviews');

admin.initializeApp();
setGlobalOptions({ region: 'europe-west1', maxInstances: 5 });

// Model and Vertex region can be changed without code: set GEMINI_MODEL or
// GEMINI_LOCATION in functions/discovery/.env.tabkha-9f4cd and redeploy.
// GEMINI_API_KEY (optional) goes in the same gitignored file.
const geminiModel = defineString('GEMINI_MODEL', { default: 'gemini-3.1-flash-lite' });
const geminiLocation = defineString('GEMINI_LOCATION', { default: 'global' });

// AL-11: keep vendorStats ratings current on every review, and regenerate the
// AI review summary every 5 reviews.
exports.summarizeReviews = onDocumentCreated(
  { document: 'reviews/{orderId}', timeoutSeconds: 120, memory: '512MiB' },
  async (event) => {
    if (!event.data) return null;
    const gemini = createGemini({
      apiKey: process.env.GEMINI_API_KEY || '',
      project: process.env.GCLOUD_PROJECT,
      location: geminiLocation.value(),
      model: geminiModel.value(),
    });
    return handleReviewCreated(
      { db: admin.firestore(), gemini, now: new Date() },
      event.params.orderId,
      event.data.data(),
    );
  },
);
