'use strict';

const cairoFormat = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'Africa/Cairo',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
});

/** 'YYYY-MM-DD' in Cairo, so "today" turns over at local midnight. */
function cairoDay(date) {
  return cairoFormat.format(date);
}

/** Firestore Timestamp, Date or millis -> millis (0 when missing). */
function toMillis(v) {
  if (v == null) return 0;
  if (typeof v.toMillis === 'function') return v.toMillis();
  if (v instanceof Date) return v.getTime();
  if (typeof v === 'number') return v;
  return 0;
}

module.exports = { cairoDay, toMillis };
