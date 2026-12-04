'use strict';

const { DRAFT_SCHEMA, ListingError, validateDraft, buildPrompt, parseInput } = require('./listing');
const { reserveCall, releaseCall } = require('./usage');

/** Only verified cooks may create listings. */
async function requireVerifiedCook(db, uid) {
  const vendor = await db.collection('vendors').doc(uid).get();
  if (!vendor.exists || vendor.get('verificationStatus') !== 'verified') {
    throw new ListingError('permission-denied', 'Only verified cooks can create listings.');
  }
  return vendor;
}

/**
 * deps: { db, gemini: { generate({ prompt, image, imageMime, audio, audioMime, schema }) -> string },
 *         dailyCap, now }
 * Returns the validated draft. It is not written anywhere: the cook reviews
 * and edits it first, then publishes through publishDish.
 */
async function generateListing(deps, uid, data) {
  const { db, gemini, dailyCap, now } = deps;
  await requireVerifiedCook(db, uid);
  const input = parseInput(data);
  await reserveCall(db, uid, dailyCap, now);

  let text;
  try {
    text = await gemini.generate({
      prompt: buildPrompt(input),
      image: input.image,
      imageMime: input.imageMime,
      audio: input.audio,
      audioMime: input.audioMime,
      schema: DRAFT_SCHEMA,
    });
  } catch (e) {
    console.error('Gemini call failed', e);
    await releaseCall(db, uid, now);
    throw new ListingError('unavailable', 'The AI service is not available right now.');
  }

  let parsed;
  try {
    parsed = JSON.parse(text);
  } catch (e) {
    await releaseCall(db, uid, now);
    throw new ListingError('internal', 'The model did not return valid JSON.');
  }
  try {
    return validateDraft(parsed);
  } catch (e) {
    await releaseCall(db, uid, now);
    throw e;
  }
}

module.exports = { generateListing, requireVerifiedCook };
