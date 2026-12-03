'use strict';

const { notify } = require('./notify');

// Exact strings written by the app / admin screen (VerificationStatus enum).
const STATUS = { pending: 'pending', verified: 'verified', rejected: 'rejected', suspended: 'suspended' };

const MESSAGES = {
  verified: {
    en: { title: 'You are approved!', body: 'Your kitchen is verified. Customers can now see your dishes.' },
    ar: { title: 'تمت الموافقة عليك!', body: 'تم توثيق مطبخك. يمكن للعملاء الآن رؤية أطباقك.' },
  },
  rejected: {
    en: { title: 'Application not approved', body: 'Open the app to see why and to resubmit.' },
    ar: { title: 'لم تتم الموافقة على الطلب', body: 'افتح التطبيق لمعرفة السبب وإعادة التقديم.' },
  },
  suspended: {
    en: { title: 'Your kitchen is suspended', body: 'Your dishes are hidden from customers for now.' },
    ar: { title: 'تم إيقاف مطبخك', body: 'أطباقك مخفية عن العملاء حاليًا.' },
  },
};

const BATCH_LIMIT = 400; // Firestore allows 500 writes per batch.

/** Sets vendorVerified on every dish of the cook that does not match yet. */
async function syncDishes(db, uid, verified) {
  const dishes = await db.collection('dishes').where('vendorId', '==', uid).get();
  const stale = dishes.docs.filter((d) => d.get('vendorVerified') !== verified);
  for (let i = 0; i < stale.length; i += BATCH_LIMIT) {
    const batch = db.batch();
    stale.slice(i, i + BATCH_LIMIT).forEach((d) => batch.update(d.ref, { vendorVerified: verified }));
    await batch.commit();
  }
  return stale.length;
}

/**
 * Reacts to a change of vendors/{uid}:
 *  - keeps vendors.isVerified and every dish's vendorVerified equal to
 *    (verificationStatus == 'verified');
 *  - pushes a notification when the status becomes verified/rejected/suspended.
 * Safe to run more than once for the same change.
 */
async function handleVendorChange(db, messaging, uid, before, after) {
  if (!after) return { skipped: 'deleted' };
  const status = after.verificationStatus;
  const shouldBeVerified = status === STATUS.verified;
  const result = { dishesUpdated: 0, notified: false };

  if (after.isVerified !== shouldBeVerified) {
    await db.collection('vendors').doc(uid).update({ isVerified: shouldBeVerified });
    result.isVerifiedFixed = true;
  }

  result.dishesUpdated = await syncDishes(db, uid, shouldBeVerified);

  const statusChanged = !before || before.verificationStatus !== status;
  const message = MESSAGES[status];
  if (statusChanged && message) {
    const userSnap = await db.collection('users').doc(uid).get();
    const lang = userSnap.get('language') === 'ar' ? 'ar' : 'en';
    const text = message[lang];
    const data = { type: 'vendor_status', status };
    if (status === STATUS.rejected && after.rejectionReason) data.reason = after.rejectionReason;
    await notify(db, messaging, { userId: uid, title: text.title, body: text.body, data });
    result.notified = true;
  }
  return result;
}

/**
 * A rejected cook has fixed her application: put it back in the admin queue.
 * verificationStatus is server-only in firestore.rules, hence a Function.
 * Throws an Error with a `code` the callable wrapper turns into an HttpsError.
 */
async function resubmitApplication(db, uid) {
  const ref = db.collection('vendors').doc(uid);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw Object.assign(new Error('No application found.'), { code: 'not-found' });
    if (snap.get('verificationStatus') !== STATUS.rejected) {
      throw Object.assign(new Error('Only a rejected application can be resubmitted.'), {
        code: 'failed-precondition',
      });
    }
    tx.update(ref, {
      verificationStatus: STATUS.pending,
      isVerified: false,
      rejectionReason: null,
    });
  });
  return { status: STATUS.pending };
}

module.exports = { handleVendorChange, resubmitApplication, syncDishes, STATUS };
