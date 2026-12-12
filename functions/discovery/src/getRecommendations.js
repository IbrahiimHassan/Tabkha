'use strict';

const { cairoDay, toMillis } = require('./time');
const { buildProfile, latestOrderMillis, orderedDishIds } = require('./profile');
const { findCandidates } = require('./candidates');
const { RANKING_SCHEMA, RankingError, buildPrompt, parseRanking, fallbackRanking } = require('./recommend');

/** Per-customer Gemini calls per Cairo day (cost control). */
const DAILY_GEMINI_CAP = 3;

/** An error with a callable code (the index wraps it in HttpsError). */
class RecommendationError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

function parseLocation(data) {
  const lat = Number(data?.lat);
  const lng = Number(data?.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180) {
    throw new RecommendationError('invalid-argument', 'Send your location as lat and lng.');
  }
  return { lat, lng };
}

/** Exactly the fields the app's Recommendation model reads, plus bookkeeping it ignores. */
function recommendationDoc(uid, ranking, now, source, latestOrderAt) {
  return {
    uid,
    ranking: ranking.map(({ dishId, reason }) => ({ dishId, reason })),
    generatedAt: now,
    source,
    basedOnLatestOrderAt: latestOrderAt ? new Date(latestOrderAt) : null,
  };
}

/**
 * AL-10: ranks nearby dishes for one signed-in customer and caches the result
 * in recommendations/{uid} (owner-readable; written only here).
 *
 *  - Cached: generated today (Cairo) and no order since -> returned as is.
 *  - No orders yet: rating + distance, "Popular near you", no model call.
 *  - Otherwise Gemini ranks ~20 candidates, at most 3 calls per Cairo day.
 *  - Model failure / invalid answer / cap reached: keep the old doc, or write
 *    the no-model ranking when there is none.
 *
 * Returns { source, ranking } for the caller; the app reads the doc anyway.
 */
async function getRecommendations({ db, gemini, now = new Date(), log = console }, uid, data) {
  if (!uid) throw new RecommendationError('unauthenticated', 'Sign in first.');
  const center = parseLocation(data);
  const user = await db.collection('users').doc(uid).get();
  if (!user.exists || user.get('role') !== 'customer') {
    throw new RecommendationError('permission-denied', 'Only customers get recommendations.');
  }

  const recRef = db.collection('recommendations').doc(uid);
  const [recSnap, ordersSnap, prefsSnap] = await Promise.all([
    recRef.get(),
    db.collection('orders').where('customerId', '==', uid).get(),
    db.collection('preferences').doc(uid).get(),
  ]);
  const existing = recSnap.exists ? recSnap.data() : null;
  const orders = ordersSnap.docs.map((d) => d.data());
  const latestOrder = latestOrderMillis(orders);
  const generatedAt = toMillis(existing?.generatedAt);

  const fresh =
    existing &&
    Array.isArray(existing.ranking) &&
    generatedAt > 0 &&
    cairoDay(new Date(generatedAt)) === cairoDay(now) &&
    latestOrder <= generatedAt;
  if (fresh) return { source: 'cache', ranking: existing.ranking };

  const write = async (ranking, source) => {
    await recRef.set(recommendationDoc(uid, ranking, now, source, latestOrder), { merge: true });
    return { source, ranking };
  };

  const dishIds = orderedDishIds(orders);
  const dishSnaps = dishIds.length ? await db.getAll(...dishIds.map((id) => db.collection('dishes').doc(id))) : [];
  const dishesById = new Map(dishSnaps.filter((s) => s.exists).map((s) => [s.id, s.data()]));
  const profile = buildProfile({ orders, dishesById, prefs: prefsSnap.exists ? prefsSnap.data() : null });

  const candidates = await findCandidates(db, center, {
    radiusKm: profile.maxDistanceKm,
    avoidAllergens: profile.avoidAllergens,
  });
  if (candidates.length === 0) return write([], 'none-nearby');
  if (profile.orderCount === 0) return write(fallbackRanking(candidates), 'popular');

  // Reserve one of today's Gemini calls.
  const day = cairoDay(now);
  const reserved = await db.runTransaction(async (tx) => {
    const snap = await tx.get(recRef);
    const used = snap.exists && snap.get('geminiDay') === day ? snap.get('geminiCallsToday') || 0 : 0;
    if (used >= DAILY_GEMINI_CAP) return false;
    tx.set(recRef, { uid, geminiDay: day, geminiCallsToday: used + 1 }, { merge: true });
    return true;
  });
  const keepOrFallback = async (why) => {
    if (existing && Array.isArray(existing.ranking)) return { source: why, ranking: existing.ranking };
    return write(fallbackRanking(candidates), 'popular');
  };
  if (!reserved) {
    log.warn?.(`getRecommendations: daily cap reached for ${uid}`);
    return keepOrFallback('capped');
  }

  try {
    const answer = await gemini.generate({ prompt: buildPrompt(profile, candidates), schema: RANKING_SCHEMA });
    const ranking = parseRanking(answer, candidates.map((c) => c.dishId));
    return await write(ranking, 'gemini');
  } catch (e) {
    const why = e instanceof RankingError ? `invalid model answer (${e.message})` : 'model call failed';
    log.error?.(`getRecommendations: kept the previous ranking for ${uid}: ${why}`);
    return keepOrFallback('kept');
  }
}

module.exports = { DAILY_GEMINI_CAP, RecommendationError, getRecommendations, parseLocation };
