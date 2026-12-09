'use strict';

const { geohashQueryBounds, distanceBetween } = require('geofire-common');

const MAX_CANDIDATES = 20;
const PER_COOK = 4;
const IN_LIMIT = 30; // Firestore 'in' filter limit

const norm = (s) => String(s).trim().toLowerCase();

function chunks(list, size) {
  const out = [];
  for (let i = 0; i < list.length; i += size) out.push(list.slice(i, i + size));
  return out;
}

/**
 * Verified cooks within [radiusKm], nearest first. Same geohash ranges on
 * vendors.geo.geohash as the app's FirestoreNearbyCooksSource (index:
 * vendors isVerified + geo.geohash), then an exact distance check.
 */
async function nearbyVendors(db, center, radiusKm) {
  const bounds = geohashQueryBounds([center.lat, center.lng], radiusKm * 1000);
  const snaps = await Promise.all(
    bounds.map(([start, end]) =>
      db.collection('vendors').where('isVerified', '==', true).orderBy('geo.geohash').startAt(start).endAt(end).get(),
    ),
  );
  const byId = new Map();
  for (const snap of snaps) {
    for (const doc of snap.docs) {
      const v = doc.data();
      if (v.verificationStatus !== 'verified' || v.isVerified !== true) continue;
      const lat = Number(v.geo?.lat);
      const lng = Number(v.geo?.lng);
      if (!Number.isFinite(lat) || !Number.isFinite(lng)) continue;
      const distanceKm = distanceBetween([lat, lng], [center.lat, center.lng]);
      if (distanceKm <= radiusKm) byId.set(doc.id, { uid: doc.id, kitchenName: v.kitchenName || '', distanceKm });
    }
  }
  return [...byId.values()].sort((a, b) => a.distanceKm - b.distanceKm || a.uid.localeCompare(b.uid));
}

/**
 * About 20 available dishes from verified cooks near [center], nearest first,
 * at most [perCook] per cook, without any of [avoidAllergens]. Each comes with
 * its cook's rating from vendorStats.
 */
async function findCandidates(db, center, { radiusKm, avoidAllergens = [], max = MAX_CANDIDATES, perCook = PER_COOK }) {
  const vendors = await nearbyVendors(db, center, radiusKm);
  if (vendors.length === 0) return [];
  const vendorById = new Map(vendors.map((v) => [v.uid, v]));
  const avoid = new Set(avoidAllergens.map(norm));

  const dishSnaps = await Promise.all(
    chunks(vendors.map((v) => v.uid), IN_LIMIT).map((ids) =>
      db
        .collection('dishes')
        .where('vendorVerified', '==', true)
        .where('isAvailable', '==', true)
        .where('vendorId', 'in', ids)
        .get(),
    ),
  );
  const dishes = dishSnaps
    .flatMap((s) => s.docs.map((d) => ({ id: d.id, ...d.data() })))
    .filter((d) => vendorById.has(d.vendorId))
    .filter((d) => typeof d.price === 'number' && Number.isFinite(d.price) && d.price >= 0)
    .filter((d) => !(Array.isArray(d.allergens) ? d.allergens : []).some((a) => avoid.has(norm(a))));

  const statsSnaps = await db.getAll(...vendors.map((v) => db.collection('vendorStats').doc(v.uid)));
  const stats = new Map(statsSnaps.filter((s) => s.exists).map((s) => [s.id, s.data()]));

  dishes.sort((a, b) => {
    const d = vendorById.get(a.vendorId).distanceKm - vendorById.get(b.vendorId).distanceKm;
    return d || a.id.localeCompare(b.id);
  });
  const perCookCount = new Map();
  const out = [];
  for (const d of dishes) {
    const n = perCookCount.get(d.vendorId) || 0;
    if (n >= perCook) continue;
    perCookCount.set(d.vendorId, n + 1);
    const v = vendorById.get(d.vendorId);
    const s = stats.get(d.vendorId);
    out.push({
      dishId: d.id,
      vendorId: d.vendorId,
      kitchenName: v.kitchenName,
      title: d.titleEn || d.titleAr || d.id,
      tags: (Array.isArray(d.tags) ? d.tags : []).map(norm),
      allergens: (Array.isArray(d.allergens) ? d.allergens : []).map(norm),
      price: d.price,
      distanceKm: Math.round(v.distanceKm * 10) / 10,
      rating: s && s.ratingCount > 0 ? s.ratingAvg : null,
      ratingCount: s?.ratingCount > 0 ? s.ratingCount : 0,
    });
    if (out.length >= max) break;
  }
  return out;
}

module.exports = { MAX_CANDIDATES, PER_COOK, findCandidates, nearbyVendors };
