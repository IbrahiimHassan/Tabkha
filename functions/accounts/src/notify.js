'use strict';

/**
 * Shared notify() helper: sends an FCM push to every device token saved on
 * users/{userId}.fcmTokens and drops tokens FCM reports as dead.
 * Never throws for "nothing to send" cases; returns a small result object.
 */
const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

async function notify(db, messaging, { userId, title, body, data = {} }) {
  const ref = db.collection('users').doc(userId);
  const snap = await ref.get();
  if (!snap.exists) return { sent: 0, skipped: 'no-user' };

  const tokens = (snap.get('fcmTokens') || []).filter((t) => typeof t === 'string' && t);
  if (tokens.length === 0) return { sent: 0, skipped: 'no-tokens' };

  const res = await messaging.sendEachForMulticast({
    tokens,
    notification: { title, body },
    // FCM data values must all be strings.
    data: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)])),
  });

  const dead = [];
  res.responses.forEach((r, i) => {
    if (!r.success && DEAD_TOKEN_CODES.has(r.error && r.error.code)) dead.push(tokens[i]);
  });
  if (dead.length > 0) {
    await ref.update({ fcmTokens: tokens.filter((t) => !dead.includes(t)) });
  }
  return { sent: res.successCount, failed: res.failureCount, pruned: dead.length };
}

module.exports = { notify };
