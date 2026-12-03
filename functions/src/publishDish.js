'use strict';

const { ListingError, validateDraft } = require('./listing');
const { requireVerifiedCook } = require('./generateListing');

/**
 * Creates the dish the cook reviewed. Clients cannot create dishes
 * (firestore.rules), so ownership and vendorVerified are set here.
 * The draft is validated again: it was edited on the device.
 */
async function publishDish(db, uid, data) {
  await requireVerifiedCook(db, uid);
  if (!data || typeof data !== 'object') throw new ListingError('invalid-argument', 'Missing request.');

  let draft;
  try {
    draft = validateDraft(data);
  } catch (e) {
    throw new ListingError('invalid-argument', e.message);
  }

  // The photo must live under the cook's own Storage folder.
  let photoUrl = null;
  if (typeof data.photoUrl === 'string' && data.photoUrl) {
    if (!data.photoUrl.includes(`dishes%2F${uid}%2F`) && !data.photoUrl.includes(`dishes/${uid}/`)) {
      throw new ListingError('invalid-argument', 'The photo must be one of your own uploads.');
    }
    photoUrl = data.photoUrl.slice(0, 2000);
  }

  const ref = db.collection('dishes').doc();
  await ref.set({
    id: ref.id,
    vendorId: uid,
    vendorVerified: true, // requireVerifiedCook guarantees it
    titleAr: draft.titleAr,
    titleEn: draft.titleEn,
    descAr: draft.descAr,
    descEn: draft.descEn,
    price: draft.price,
    photoUrl,
    tags: draft.tags,
    allergens: draft.allergens,
    servings: draft.servings,
    isAvailable: true,
  });
  return { id: ref.id };
}

module.exports = { publishDish };
