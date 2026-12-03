'use strict';

const { ListingError } = require('./listing');

/** Per-cook daily cap on model calls (cost control). */
const DEFAULT_DAILY_CAP = 20;

const dayKey = (now) => now.toISOString().slice(0, 10); // UTC day

function usageRef(db, uid, now) {
  return db.collection('llmUsage').doc(`${uid}_${dayKey(now)}`);
}

/** Takes one call from today's allowance, or throws resource-exhausted. */
async function reserveCall(db, uid, cap, now = new Date()) {
  const ref = usageRef(db, uid, now);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const used = snap.exists ? snap.get('count') || 0 : 0;
    if (used >= cap) {
      throw new ListingError('resource-exhausted', `Daily limit of ${cap} AI listings reached. Try again tomorrow.`);
    }
    tx.set(ref, { uid, day: dayKey(now), count: used + 1 }, { merge: true });
  });
}

/** Gives the call back when the model failed, so errors do not eat the cap. */
async function releaseCall(db, uid, now = new Date()) {
  const ref = usageRef(db, uid, now);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const used = snap.exists ? snap.get('count') || 0 : 0;
    if (used > 0) tx.update(ref, { count: used - 1 });
  });
}

module.exports = { DEFAULT_DAILY_CAP, reserveCall, releaseCall };
