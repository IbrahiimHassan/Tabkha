'use strict';

/** A new summary is generated each time the review count reaches a multiple of this. */
const SUMMARY_EVERY = 5;

/** Per-cook daily cap on summary calls (cost control). */
const DAILY_SUMMARY_CAP = 3;

/** Ratings are whole stars, 1..5. */
function isValidRating(rating) {
  return Number.isInteger(rating) && rating >= 1 && rating <= 5;
}

/**
 * Adds one rating. Keeps an exact `ratingSum` so the average does not drift;
 * older docs without it (app seed data) are rebuilt from avg * count.
 */
function nextStats(old, rating) {
  const count = Number.isInteger(old?.ratingCount) && old.ratingCount > 0 ? old.ratingCount : 0;
  const avg = typeof old?.ratingAvg === 'number' && Number.isFinite(old.ratingAvg) ? old.ratingAvg : 0;
  const sum = Number.isInteger(old?.ratingSum) ? old.ratingSum : Math.round(avg * count);
  const ratingSum = sum + rating;
  const ratingCount = count + 1;
  return {
    ratingSum,
    ratingCount,
    ratingAvg: Math.round((ratingSum / ratingCount) * 100) / 100,
  };
}

/** True only when the count moves onto 5, 10, 15, ... */
function crossedThreshold(oldCount, newCount, every = SUMMARY_EVERY) {
  if (newCount <= oldCount) return false;
  return Math.floor(newCount / every) > Math.floor(oldCount / every);
}

const dayKey = (now) => now.toISOString().slice(0, 10); // UTC day

/** Summary calls already used today, from the counters on vendorStats. */
function callsToday(stats, now) {
  return stats?.summaryDay === dayKey(now) && Number.isInteger(stats?.summaryCallsToday)
    ? stats.summaryCallsToday
    : 0;
}

module.exports = {
  SUMMARY_EVERY,
  DAILY_SUMMARY_CAP,
  isValidRating,
  nextStats,
  crossedThreshold,
  callsToday,
  dayKey,
};
