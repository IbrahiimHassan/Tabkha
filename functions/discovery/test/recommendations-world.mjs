// A small seeded world for the AL-10 tests: cooks around Cairo, dishes,
// ratings, one customer with orders and preferences.
import { createRequire } from 'node:module';
import { FakeFirestore } from './fakes.mjs';

const require = createRequire(import.meta.url);
const { geohashForLocation } = require('geofire-common');

export const CAIRO = { lat: 30.0444, lng: 31.2357 };

const vendor = (uid, lat, lng, over = {}) => ({
  uid,
  kitchenName: `${uid} kitchen`,
  geo: { lat, lng, geohash: geohashForLocation([lat, lng]) },
  isVerified: true,
  verificationStatus: 'verified',
  ...over,
});

const dish = (id, vendorId, over = {}) => ({
  id,
  vendorId,
  vendorVerified: true,
  isAvailable: true,
  titleEn: id,
  titleAr: id,
  price: 80,
  tags: [],
  allergens: [],
  ...over,
});

export function seedWorld({ withOrders = true } = {}) {
  const db = new FakeFirestore();
  db.seed('users/cust1', { uid: 'cust1', role: 'customer' });
  db.seed('users/cook1', { uid: 'cook1', role: 'cook' });

  // Maadi (~9.6 km), Nasr City (~9.3 km), Alexandria (far).
  db.seed('vendors/maadi', vendor('maadi', 29.9602, 31.2569));
  db.seed('vendors/nasr', vendor('nasr', 30.0626, 31.33));
  db.seed('vendors/alex', vendor('alex', 31.2, 29.9));
  db.seed('vendors/pending', vendor('pending', 30.05, 31.24, { isVerified: false, verificationStatus: 'pending' }));
  db.seed('vendors/suspended', vendor('suspended', 30.05, 31.24, { isVerified: true, verificationStatus: 'suspended' }));

  for (const [id, over] of [
    ['m1', { tags: ['low-carb', 'healthy'], price: 95 }],
    ['m2', { tags: ['low-carb'], price: 70 }],
    ['m3', { tags: ['traditional'], price: 140 }],
    ['m4', { tags: ['dessert'], price: 60 }],
    ['m5', { tags: ['healthy'], price: 85 }],
    ['m6', { tags: ['vegan'], allergens: ['Gluten'] }],
    ['m7', { tags: ['vegan'], isAvailable: false }],
  ]) {
    db.seed(`dishes/${id}`, dish(id, 'maadi', over));
  }
  db.seed('dishes/n1', dish('n1', 'nasr', { tags: ['spicy'], price: 120 }));
  db.seed('dishes/n2', dish('n2', 'nasr', { tags: ['healthy'], price: 90 }));
  db.seed('dishes/a1', dish('a1', 'alex'));
  db.seed('dishes/p1', dish('p1', 'pending', { vendorVerified: false }));

  db.seed('vendorStats/maadi', { vendorId: 'maadi', ratingAvg: 4.8, ratingCount: 42 });
  db.seed('vendorStats/nasr', { vendorId: 'nasr', ratingAvg: 4.9, ratingCount: 10 });

  db.seed('preferences/cust1', { uid: 'cust1', diet: 'Healthy', avoidAllergens: ['gluten'], maxDistance: 20 });

  if (withOrders) {
    const order = (id, day, items, over = {}) =>
      db.seed(`orders/${id}`, {
        id,
        customerId: 'cust1',
        vendorId: 'maadi',
        items,
        total: items.reduce((s, i) => s + i.price * i.quantity, 0),
        status: 'delivered',
        createdAt: new Date(`2026-12-0${day}T12:00:00Z`),
        ...over,
      });
    order('o1', 1, [{ dishId: 'm1', name: 'Zucchini', price: 95, quantity: 1 }]);
    order('o2', 2, [{ dishId: 'm1', name: 'Zucchini', price: 95, quantity: 2 }, { dishId: 'm2', name: 'Salad', price: 70, quantity: 1 }]);
    order('o3', 3, [{ dishId: 'm3', name: 'Molokhia', price: 140, quantity: 1 }], { status: 'rejected' });
    db.seed('orders/other', { id: 'other', customerId: 'cust2', vendorId: 'nasr', items: [], total: 999, createdAt: new Date() });
  }
  return db;
}

/** Adds a new order for cust1 at [at]. */
export function addOrder(db, id, at) {
  db.seed(`orders/${id}`, {
    id,
    customerId: 'cust1',
    vendorId: 'nasr',
    items: [{ dishId: 'n2', name: 'Bowl', price: 90, quantity: 1 }],
    total: 90,
    status: 'placed',
    createdAt: at,
  });
}
