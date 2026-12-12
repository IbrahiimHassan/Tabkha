'use strict';

const { toMillis } = require('./time');

const MAX_ORDERS = 50;
const DEFAULT_DISTANCE_KM = 10;
const MAX_DISTANCE_KM = 50;
const IGNORED_STATUSES = new Set(['rejected', 'cancelled']);

const norm = (s) => String(s).trim().toLowerCase();

/** Customer's placed orders, newest first (rejected / cancelled ignored). */
function placedOrders(orders) {
  return orders
    .filter((o) => o && !IGNORED_STATUSES.has(o.status))
    .sort((a, b) => toMillis(b.createdAt) - toMillis(a.createdAt))
    .slice(0, MAX_ORDERS);
}

function topCounts(counts, n, min = 1) {
  return [...counts.entries()]
    .filter(([, c]) => c >= min)
    .sort((a, b) => b[1] - a[1] || String(a[0]).localeCompare(String(b[0])))
    .slice(0, n);
}

/**
 * A small taste profile from past orders and saved preferences. Only facts
 * the model may use in its reasons.
 *
 * @param orders     the customer's `orders` docs
 * @param dishesById tags of the dishes she ordered, by dish id
 * @param prefs      her `preferences` doc, or null
 */
function buildProfile({ orders, dishesById = new Map(), prefs = null }) {
  const placed = placedOrders(orders);
  const tagCounts = new Map();
  const dishOrders = new Map(); // dishId -> { name, times }
  const cookOrders = new Map(); // vendorId -> times
  let spend = 0;

  for (const o of placed) {
    spend += typeof o.total === 'number' && Number.isFinite(o.total) ? o.total : 0;
    cookOrders.set(o.vendorId, (cookOrders.get(o.vendorId) || 0) + 1);
    const seen = new Set();
    for (const item of Array.isArray(o.items) ? o.items : []) {
      if (!item?.dishId || seen.has(item.dishId)) continue;
      seen.add(item.dishId);
      const d = dishOrders.get(item.dishId) || { name: item.name || item.dishId, times: 0 };
      d.times += 1;
      dishOrders.set(item.dishId, d);
      for (const t of dishesById.get(item.dishId)?.tags || []) {
        tagCounts.set(norm(t), (tagCounts.get(norm(t)) || 0) + 1);
      }
    }
  }

  const maxDistance = Number(prefs?.maxDistance);
  const num = (v) => (v != null && Number.isFinite(Number(v)) ? Number(v) : null);
  // AL-5 "I prefer" tags; an older single diet counts as one of them.
  const preferredTags = [
    ...new Set(
      [...(Array.isArray(prefs?.preferredTags) ? prefs.preferredTags : []), ...(prefs?.diet ? [prefs.diet] : [])]
        .filter((t) => typeof t === 'string' && t.trim())
        .map(norm),
    ),
  ].slice(0, 10);
  return {
    orderCount: placed.length,
    favoriteTags: topCounts(tagCounts, 5).map(([t]) => t),
    averageSpend: placed.length ? Math.round(spend / placed.length) : null,
    reorderedDishes: topCounts(new Map([...dishOrders].map(([id, d]) => [id, d.times])), 5, 2).map(
      ([id, times]) => ({ dishId: id, name: dishOrders.get(id).name, times }),
    ),
    reorderedCookIds: topCounts(cookOrders, 5, 2).map(([id]) => id),
    diet: typeof prefs?.diet === 'string' && prefs.diet ? norm(prefs.diet) : null,
    preferredTags,
    avoidAllergens: (Array.isArray(prefs?.avoidAllergens) ? prefs.avoidAllergens : []).map(norm),
    budgetMin: num(prefs?.budgetMin),
    budget: num(prefs?.budget),
    maxDistanceKm: Number.isFinite(maxDistance) && maxDistance > 0
      ? Math.min(maxDistance, MAX_DISTANCE_KM)
      : DEFAULT_DISTANCE_KM,
  };
}

/** Newest order time, to tell whether a cached ranking is out of date. */
function latestOrderMillis(orders) {
  return placedOrders(orders).reduce((m, o) => Math.max(m, toMillis(o.createdAt)), 0);
}

/** Dish ids ordered, to look up their tags. */
function orderedDishIds(orders) {
  const ids = new Set();
  for (const o of placedOrders(orders)) {
    for (const item of Array.isArray(o.items) ? o.items : []) if (item?.dishId) ids.add(item.dishId);
  }
  return [...ids];
}

module.exports = {
  DEFAULT_DISTANCE_KM,
  MAX_DISTANCE_KM,
  buildProfile,
  latestOrderMillis,
  orderedDishIds,
  placedOrders,
};
