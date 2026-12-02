import {HttpsError} from 'firebase-functions/v2/https';

export interface CheckoutInput {
  vendorId: string;
  items: {dishId: string; quantity: number}[];
  promoCode: string | null;
  deliveryMethod: 'pickup' | 'delivery';
  address: {street: string; details: string} | null;
  scheduledFor: string | null;
}

export interface PricedCheckout {
  input: CheckoutInput;
  kitchenName: string;
  items: {dishId: string; name: string; price: number; quantity: number}[];
  subtotalCents: number;
  discountCents: number;
  deliveryFeeCents: number;
  commissionCents: number;
  totalCents: number;
  capacityUnits: number;
  serviceDay: string;
  currency: 'EGP';
}

export type Data = Record<string, unknown>;

export function object(value: unknown): Data {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    throw new HttpsError('invalid-argument', 'Expected an object.');
  }
  return value as Data;
}

export function documentId(value: unknown): string {
  if (typeof value !== 'string' || !/^[a-zA-Z0-9_-]{1,128}$/.test(value)) {
    throw new HttpsError('invalid-argument', 'Invalid document ID.');
  }
  return value;
}

function text(value: unknown, max: number): string {
  if (typeof value !== 'string' || value.length > max) {
    throw new HttpsError('invalid-argument', 'Invalid text field.');
  }
  return value.trim();
}

export function parseCheckout(value: unknown, now = new Date()): CheckoutInput {
  const data = object(value);
  const vendorId = documentId(data.vendorId);
  if (!Array.isArray(data.items) || data.items.length < 1 || data.items.length > 20) {
    throw new HttpsError('invalid-argument', 'Choose between 1 and 20 dishes.');
  }
  const seen = new Set<string>();
  const items = data.items.map((entry) => {
    const item = object(entry);
    const dishId = documentId(item.dishId);
    if (seen.has(dishId) || !Number.isInteger(item.quantity) ||
        (item.quantity as number) < 1 || (item.quantity as number) > 99) {
      throw new HttpsError('invalid-argument', 'Invalid dish quantity or duplicate dish.');
    }
    seen.add(dishId);
    return {dishId, quantity: item.quantity as number};
  });
  if (data.deliveryMethod !== 'pickup' && data.deliveryMethod !== 'delivery') {
    throw new HttpsError('invalid-argument', 'Choose pickup or delivery.');
  }
  let address: CheckoutInput['address'] = null;
  if (data.deliveryMethod === 'delivery') {
    const value = object(data.address);
    address = {street: text(value.street, 300), details: text(value.details ?? '', 500)};
    if (address.street.length < 6) throw new HttpsError('invalid-argument', 'Add a complete delivery address.');
  }
  let scheduledFor: string | null = null;
  if (data.scheduledFor != null) {
    const parsed = Date.parse(text(data.scheduledFor, 50));
    if (!Number.isFinite(parsed) || parsed <= now.getTime() || parsed > now.getTime() + 7 * 86400000) {
      throw new HttpsError('invalid-argument', 'Choose a future time within the next seven days.');
    }
    scheduledFor = new Date(parsed).toISOString();
  }
  const promoCode = data.promoCode == null ? null : text(data.promoCode, 40).toUpperCase();
  if (promoCode !== null && !/^[A-Z0-9_-]{1,40}$/.test(promoCode)) {
    throw new HttpsError('invalid-argument', 'Invalid promo code.');
  }
  return {vendorId, items, promoCode, deliveryMethod: data.deliveryMethod, address, scheduledFor};
}

export function cairoTime(date: Date): {day: string; minute: number} {
  const parts = new Intl.DateTimeFormat('en-GB', {timeZone: 'Africa/Cairo',
    year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23'})
    .formatToParts(date);
  const get = (key: string) => parts.find((part) => part.type === key)!.value;
  return {day: `${get('year')}-${get('month')}-${get('day')}`,
    minute: Number(get('hour')) * 60 + Number(get('minute'))};
}

export function priceCheckout(input: CheckoutInput, vendor: Data | undefined,
  dishes: (Data | undefined)[], promo: Data | undefined, now: Date, bookedUnits = 0): PricedCheckout {
  if (!vendor || vendor.isVerified !== true || vendor.verificationStatus !== 'verified') {
    throw new HttpsError('failed-precondition', 'This kitchen is not accepting orders.');
  }
  const cutoff = typeof vendor.cutoffTime === 'string' ? /^(\d{2}):(\d{2})$/.exec(vendor.cutoffTime) : null;
  if (!cutoff || Number(cutoff[1]) > 23 || Number(cutoff[2]) > 59) {
    throw new HttpsError('failed-precondition', 'The kitchen cutoff time is unavailable.');
  }
  const current = cairoTime(now);
  const service = input.scheduledFor ? cairoTime(new Date(input.scheduledFor)) : current;
  if (service.day < current.day || (service.day === current.day && current.minute >= Number(cutoff[1]) * 60 + Number(cutoff[2]))) {
    throw new HttpsError('failed-precondition', 'This kitchen has closed orders for this day.');
  }
  const capacityUnits = input.items.reduce((sum, item) => sum + item.quantity, 0);
  if (!Number.isSafeInteger(vendor.dailyCapacity) || (vendor.dailyCapacity as number) < bookedUnits + capacityUnits) {
    throw new HttpsError('resource-exhausted', 'This kitchen has reached its daily capacity.');
  }
  const items = input.items.map((item, index) => {
    const dish = dishes[index];
    if (!dish || dish.vendorId !== input.vendorId || dish.vendorVerified !== true || dish.isAvailable !== true ||
        typeof dish.price !== 'number' || !Number.isFinite(dish.price) || dish.price <= 0 || dish.price > 100000) {
      throw new HttpsError('failed-precondition', 'A dish is unavailable or belongs to another kitchen.');
    }
    return {dishId: item.dishId, name: typeof dish.titleEn === 'string' ? dish.titleEn : item.dishId,
      price: Math.round(dish.price * 100) / 100, quantity: item.quantity};
  });
  const subtotalCents = items.reduce((sum, item) => sum + Math.round(item.price * 100) * item.quantity, 0);
  let percent = 0;
  if (input.promoCode) {
    if (!promo || promo.active !== true || !Number.isInteger(promo.percent) ||
        (promo.percent as number) < 1 || (promo.percent as number) > 100 ||
        !Number.isInteger(promo.usedCount) || !Number.isInteger(promo.maxUses) ||
        (promo.usedCount as number) < 0 || (promo.usedCount as number) >= (promo.maxUses as number)) {
      throw new HttpsError('failed-precondition', 'This promo code is no longer available.');
    }
    percent = promo.percent as number;
  }
  const discountCents = Math.round(subtotalCents * percent / 100);
  const deliveryFeeCents = input.deliveryMethod === 'delivery' ? 1500 : 0;
  return {input, items, kitchenName: String(vendor.kitchenName ?? ''), capacityUnits, serviceDay: service.day,
    subtotalCents, discountCents, deliveryFeeCents, commissionCents: Math.round(subtotalCents * .1),
    totalCents: subtotalCents - discountCents + deliveryFeeCents, currency: 'EGP'};
}

export function samePrices(a: PricedCheckout, b: PricedCheckout): boolean {
  return a.totalCents === b.totalCents && a.discountCents === b.discountCents &&
    a.subtotalCents === b.subtotalCents && a.items.every((item, i) => item.price === b.items[i]?.price && item.quantity === b.items[i]?.quantity);
}
