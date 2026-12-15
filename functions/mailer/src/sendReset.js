'use strict';

const crypto = require('crypto');
const { HttpsError } = require('firebase-functions/v2/https');
const { buildEmail, toTabkhaLink } = require('./resetEmail');

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const HOUR = 60 * 60 * 1000;
const LIMITS = {
  perEmail: { max: 3, windowMs: HOUR },
  perIp: { max: 20, windowMs: HOUR },
};

function hashKey(prefix, value) {
  return `${prefix}_${crypto.createHash('sha256').update(String(value)).digest('hex').slice(0, 40)}`;
}

/**
 * Sends one reset email. Collaborators are injected so this is unit-testable:
 *  - auth:      firebase-admin Auth (getUserByEmail, generatePasswordResetLink)
 *  - transport: nodemailer transport (sendMail)
 *  - rate:      { hit(key, max, windowMs) -> Promise<boolean> }  true = allowed
 */
async function sendReset({ auth, transport, rate, from, email, lang, ip }) {
  const address = typeof email === 'string' ? email.trim().toLowerCase() : '';
  if (!EMAIL_RE.test(address) || address.length > 254) {
    throw new HttpsError('invalid-argument', 'Enter a valid email address.');
  }

  const okEmail = await rate.hit(hashKey('e', address), LIMITS.perEmail.max, LIMITS.perEmail.windowMs);
  const okIp = ip ? await rate.hit(hashKey('i', ip), LIMITS.perIp.max, LIMITS.perIp.windowMs) : true;
  if (!okEmail || !okIp) {
    throw new HttpsError('resource-exhausted', 'Too many requests. Try again later.');
  }

  try {
    await auth.getUserByEmail(address);
  } catch (e) {
    if (e && e.code === 'auth/user-not-found') {
      throw new HttpsError('not-found', 'There is no account with this email.');
    }
    throw e;
  }

  const firebaseLink = await auth.generatePasswordResetLink(address);
  const link = toTabkhaLink(firebaseLink, lang);
  const { subject, html, text } = buildEmail({ email: address, link });
  await transport.sendMail({ from, to: address, subject, html, text });
  return { ok: true };
}

/** Firestore-backed counter: at most `max` hits per `windowMs` for a key. */
function firestoreRate(db, now = () => Date.now()) {
  return {
    async hit(key, max, windowMs) {
      const ref = db.collection('mailRateLimits').doc(key);
      return db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        const t = now();
        const recent = ((snap.exists && snap.data().hits) || []).filter((x) => t - x < windowMs);
        if (recent.length >= max) return false;
        recent.push(t);
        tx.set(ref, { hits: recent, updatedAt: t });
        return true;
      });
    },
  };
}

module.exports = { sendReset, firestoreRate, LIMITS, hashKey };
