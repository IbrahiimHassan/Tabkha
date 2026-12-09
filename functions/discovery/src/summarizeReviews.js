'use strict';

const {
  DAILY_SUMMARY_CAP,
  isValidRating,
  nextStats,
  crossedThreshold,
  callsToday,
  dayKey,
} = require('./stats');
const {
  MAX_REVIEWS,
  SUMMARY_SCHEMA,
  SummaryError,
  usableReviews,
  buildPrompt,
  parseSummary,
  formatSummary,
} = require('./summary');

/**
 * Handles one new `reviews/{orderId}` doc (AL-11).
 *
 * 1. In one transaction: adds the rating to `vendorStats/{vendorId}`
 *    (ratingSum, ratingCount, ratingAvg) and records the review under
 *    `vendorStats/{vendorId}/counted/{orderId}`, so a retried event is not
 *    counted twice. If the count crosses 5, 10, 15... and today's cap allows,
 *    it also reserves one summary call.
 * 2. Outside the transaction: reads her latest reviews and asks Gemini.
 * 3. In a second transaction: writes reviewSummary + summaryAt, unless a
 *    summary for an equal or higher count is already there.
 *
 * Any model failure keeps the previous summary. Logs never include review text.
 *
 * Returns what happened, for tests and logs.
 */
async function handleReviewCreated({ db, gemini, now = new Date(), log = console }, orderId, review) {
  const vendorId = review?.vendorId;
  const rating = review?.rating;
  if (typeof vendorId !== 'string' || vendorId.length === 0 || !isValidRating(rating)) {
    log.warn?.(`summarizeReviews: skipped review ${orderId}: missing vendorId or invalid rating`);
    return { skipped: 'invalid-review' };
  }

  const statsRef = db.collection('vendorStats').doc(vendorId);
  const markRef = statsRef.collection('counted').doc(orderId);

  const counted = await db.runTransaction(async (tx) => {
    const mark = await tx.get(markRef);
    const statsSnap = await tx.get(statsRef);
    if (mark.exists) return { duplicate: true };
    const old = statsSnap.exists ? statsSnap.data() : {};
    const next = nextStats(old, rating);
    const crossed = crossedThreshold(next.ratingCount - 1, next.ratingCount);
    const used = callsToday(old, now);
    const summarize = crossed && used < DAILY_SUMMARY_CAP;
    const update = { vendorId, ...next };
    if (summarize) {
      update.summaryDay = dayKey(now);
      update.summaryCallsToday = used + 1;
    }
    tx.set(statsRef, update, { merge: true });
    tx.set(markRef, { orderId, countedAt: now });
    return { duplicate: false, ...next, crossed, summarize };
  });

  if (counted.duplicate) return { skipped: 'duplicate' };
  const result = { ratingAvg: counted.ratingAvg, ratingCount: counted.ratingCount, summary: 'not-due' };
  if (!counted.crossed) return result;
  if (!counted.summarize) {
    log.warn?.(`summarizeReviews: daily cap reached for vendor ${vendorId}`);
    return { ...result, summary: 'capped' };
  }

  let text;
  try {
    const snap = await db
      .collection('reviews')
      .where('vendorId', '==', vendorId)
      .orderBy('createdAt', 'desc')
      .limit(MAX_REVIEWS)
      .get();
    const reviews = usableReviews(snap.docs.map((d) => d.data()));
    if (reviews.length === 0) return { ...result, summary: 'no-comments' };
    const answer = await gemini.generate({ prompt: buildPrompt(reviews), schema: SUMMARY_SCHEMA });
    text = formatSummary(parseSummary(answer));
  } catch (e) {
    const why = e instanceof SummaryError ? `invalid model answer (${e.message})` : 'model or query failed';
    log.error?.(`summarizeReviews: kept the old summary for vendor ${vendorId}: ${why}`);
    return { ...result, summary: 'failed' };
  }

  const written = await db.runTransaction(async (tx) => {
    const snap = await tx.get(statsRef);
    const forCount = snap.exists ? snap.get('summaryForCount') : undefined;
    if (Number.isInteger(forCount) && forCount >= counted.ratingCount) return false;
    tx.set(
      statsRef,
      { reviewSummary: text, summaryAt: now, summaryForCount: counted.ratingCount },
      { merge: true },
    );
    return true;
  });
  return { ...result, summary: written ? 'written' : 'stale' };
}

module.exports = { handleReviewCreated };
