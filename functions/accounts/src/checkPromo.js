'use strict';

// Lets a signed-in customer ask "is this promo code valid, and how much is it
// worth?" without being able to read the promoCodes collection (Firestore rules
// keep it admin-only). The checkout function still re-checks the code and
// counts its use when the order is placed.
async function checkPromo(db, input) {
  const code = typeof input === 'string' ? input.trim().toUpperCase() : '';
  if (!/^[A-Z0-9_-]{1,40}$/.test(code)) return { valid: false };
  const snap = await db.doc(`promoCodes/${code}`).get();
  if (!snap.exists) return { valid: false };
  const p = snap.data();
  const ok =
    p.active === true &&
    Number.isInteger(p.percent) && p.percent >= 1 && p.percent <= 100 &&
    Number.isInteger(p.usedCount) && Number.isInteger(p.maxUses) &&
    p.usedCount >= 0 && p.usedCount < p.maxUses;
  return ok ? { valid: true, code, percent: p.percent } : { valid: false };
}

module.exports = { checkPromo };
