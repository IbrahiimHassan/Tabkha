import {randomUUID} from 'node:crypto';
import {FieldPath, Firestore, Timestamp} from 'firebase-admin/firestore';
import {logger} from 'firebase-functions';
import {cairoTime, Data} from '../checkout/domain';

export interface InsightWeek {key: string; weekOf: Date; start: Date; end: Date}
type Generator = (metrics: Data, language: string) => Promise<string>;

export function cairoMidnight(day: string): Date {
  const target = Date.parse(`${day}T00:00:00Z`);
  let low = target - 12 * 60 * 60 * 1000;
  let high = target + 12 * 60 * 60 * 1000;
  // Find the first instant of the Cairo date. On the spring DST transition
  // midnight does not exist; this correctly returns the day's first 01:00.
  while (high - low > 1) {
    const middle = Math.floor((low + high) / 2);
    if (cairoTime(new Date(middle)).day < day) low = middle;
    else high = middle;
  }
  return new Date(high);
}

/** Previous complete Monday-Sunday calendar week, including Cairo DST changes. */
export function previousInsightWeek(now: Date): InsightWeek {
  const local = new Date(`${cairoTime(now).day}T00:00:00Z`);
  local.setUTCDate(local.getUTCDate() - (local.getUTCDay() + 6) % 7);
  const endDay = local.toISOString().slice(0, 10);
  local.setUTCDate(local.getUTCDate() - 7);
  const key = local.toISOString().slice(0, 10);
  return {key, weekOf: local, start: cairoMidnight(key), end: cairoMidnight(endDay)};
}

export function insightMetrics(orders: Data[], week: InsightWeek): Data {
  const ownWeek = orders.filter((order) => order.createdAt instanceof Timestamp &&
    order.createdAt.toMillis() >= week.start.getTime() && order.createdAt.toMillis() < week.end.getTime());
  const completed = ownWeek.filter((order) => ['delivered', 'rated'].includes(String(order.status)));
  const dishes = new Map<string, {name: string; quantity: number}>();
  const days = new Map<string, number>();
  let grossCents = 0;
  let unitsSold = 0;
  for (const order of completed) {
    if (typeof order.subtotal === 'number' && Number.isFinite(order.subtotal) && order.subtotal >= 0) {
      grossCents += Math.round(order.subtotal * 100);
    }
    const day = cairoTime((order.createdAt as Timestamp).toDate()).day;
    days.set(day, (days.get(day) ?? 0) + 1);
    for (const item of Array.isArray(order.items) ? order.items : []) {
      if (!item || typeof item.dishId !== 'string' || typeof item.name !== 'string' ||
          !Number.isSafeInteger(item.quantity) || item.quantity <= 0) continue;
      const old = dishes.get(item.dishId);
      dishes.set(item.dishId, {name: item.name.slice(0, 200), quantity: (old?.quantity ?? 0) + item.quantity});
      unitsSold += item.quantity;
    }
  }
  const ranked = [...dishes.entries()].sort((a, b) => b[1].quantity - a[1].quantity || a[0].localeCompare(b[0]));
  const best = ranked[0]?.[1];
  const busiest = [...days].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))[0];
  const firstDay = new Date(`${cairoTime(week.start).day}T00:00:00Z`);
  const dailyOrders = Array.from({length: 7}, (_, offset) => {
    const date = new Date(firstDay);
    date.setUTCDate(date.getUTCDate() + offset);
    const key = date.toISOString().slice(0, 10);
    return {date: key, orders: days.get(key) ?? 0};
  });
  return {orderCount: ownWeek.length, completedOrders: completed.length,
    cancelledOrders: ownWeek.filter((order) => ['cancelled', 'rejected'].includes(String(order.status))).length,
    unitsSold, grossSales: grossCents / 100, bestSellingDish: best?.name ?? null,
    bestSellingQuantity: best?.quantity ?? 0, busiestDay: busiest?.[0] ?? null,
    busiestDayOrders: busiest?.[1] ?? 0, periodStart: week.start.toISOString(), periodEnd: week.end.toISOString(),
    dailyOrders, topDishes: ranked.slice(0, 5).map(([dishId, dish]) => ({dishId, ...dish}))};
}

export function premium(subscription: Data | undefined, now: Date): boolean {
  return subscription?.plan === 'premium' && ['simulated', 'active'].includes(String(subscription.status)) &&
    (subscription.renewsAt == null || subscription.renewsAt instanceof Timestamp && subscription.renewsAt.toMillis() > now.getTime());
}

/** A lease avoids concurrent model calls; the final transaction rechecks entitlement. */
export class WeeklyInsightService {
  constructor(private readonly db: Firestore, private readonly generate: Generator,
    private readonly now: () => Date = () => new Date()) {}

  async forVendor(vendorId: string, week: InsightWeek): Promise<boolean> {
    const id = `${vendorId}_${week.key}`;
    const ref = this.db.doc(`insights/${id}`);
    const job = this.db.doc(`insightGenerationJobs/${id}`);
    const subscriptionRef = this.db.doc(`subscriptions/${vendorId}`);
    const vendorRef = this.db.doc(`vendors/${vendorId}`);
    const attemptId = randomUUID();
    const language = await this.db.runTransaction(async (tx) => {
      const [insight, subscription, vendor, user, lease] = await tx.getAll(ref, subscriptionRef,
        vendorRef, this.db.doc(`users/${vendorId}`), job);
      if (insight.exists || !premium(subscription.data(), this.now()) || user.data()?.role !== 'cook' ||
          vendor.data()?.isVerified !== true || vendor.data()?.verificationStatus !== 'verified') return null;
      if (Number(lease.data()?.leaseUntilMs ?? 0) > this.now().getTime()) throw new Error('Insight generation is already in progress');
      tx.set(job, {attemptId, leaseUntilMs: this.now().getTime() + 120000});
      return user.data()?.language === 'ar' ? 'ar' : 'en';
    });
    if (!language) return false;
    try {
      // Only the cook's own order data enters the aggregation. No names, addresses or contacts go to Gemini.
      const orders = await this.db.collection('orders').where('vendorId', '==', vendorId)
        .where('createdAt', '>=', Timestamp.fromDate(week.start))
        .where('createdAt', '<', Timestamp.fromDate(week.end)).get();
      const metrics = insightMetrics(orders.docs.map((doc) => doc.data()), week);
      const text = metrics.completedOrders === 0
        ? (language === 'ar' ? 'لا توجد طلبات مكتملة خلال هذا الأسبوع. ستظهر الأطباق الأكثر مبيعًا وأيام النشاط بعد إكمال الطلبات.'
          : 'No completed orders this week. Best-selling dishes and busiest days will appear after you complete orders.')
        : await this.generate(metrics, language);
      if (typeof text !== 'string' || !text.trim() || text.length > 1500) throw new Error('Invalid weekly insight text');
      return await this.db.runTransaction(async (tx) => {
        const [existing, subscription, vendor, lease] = await tx.getAll(ref, subscriptionRef, vendorRef, job);
        if (lease.data()?.attemptId !== attemptId) throw new Error('Insight generation lease changed');
        tx.set(job, {attemptId, leaseUntilMs: 0});
        if (existing.exists || !premium(subscription.data(), this.now()) || vendor.data()?.isVerified !== true ||
            vendor.data()?.verificationStatus !== 'verified') return false;
        tx.create(ref, {vendorId, weekOf: Timestamp.fromDate(week.weekOf), text: text.trim(),
          metrics: {...metrics, reportKind: 'weekly', generatedAt: this.now().toISOString()}});
        return true;
      });
    } catch (error) {
      await this.db.runTransaction(async (tx) => {
        if ((await tx.get(job)).data()?.attemptId === attemptId) tx.set(job, {attemptId, leaseUntilMs: 0});
      });
      throw error;
    }
  }

  /** Checkpointed pages keep each invocation bounded; the continuation worker drains remaining pages. */
  async run(scheduledAt: Date): Promise<number> {
    const week = previousInsightWeek(scheduledAt);
    const progressRef = this.db.doc(`weeklyInsightRuns/${week.key}`);
    const attemptId = randomUUID();
    const saved = await this.db.runTransaction(async (tx) => {
      const current = (await tx.get(progressRef)).data();
      if (current?.complete === true || Number(current?.leaseUntilMs ?? 0) > this.now().getTime()) return null;
      const state: Data = {...current, scheduledAt: Timestamp.fromDate(scheduledAt), updatedAt: Timestamp.fromDate(this.now()),
        complete: false, attemptId, leaseUntilMs: this.now().getTime() + 600000};
      tx.set(progressRef, state);
      return state;
    });
    if (!saved) return 0;
    const failed: string[] = [];
    let written = 0;
    const retryIds = Array.isArray(saved.retryIds) ? saved.retryIds.filter((id): id is string => typeof id === 'string') : [];
    const process = async (vendorId: string) => {
      try { if (await this.forVendor(vendorId, week)) written++; }
      catch { failed.push(vendorId); logger.error('Weekly insight generation failed', {vendorId, week: week.key}); }
    };
    // At most ten 30-second model requests fit inside the 540-second invocation.
    // Reserve fresh-page capacity until the scan ends, even if an earlier cohort keeps failing.
    const retryLimit = saved.scannedAll === true ? 10 : 5;
    const retryBatch = retryIds.slice(0, retryLimit);
    failed.push(...retryIds.slice(retryLimit));
    for (const vendorId of retryBatch) await process(vendorId);
    const slots = 10 - retryBatch.length;
    let cursor = saved.cursor;
    let scannedAll = saved.scannedAll === true;
    if (!scannedAll && slots > 0) {
      let query = this.db.collection('subscriptions').where('plan', '==', 'premium')
        .orderBy(FieldPath.documentId()).limit(slots);
      if (typeof cursor === 'string') query = query.startAfter(cursor);
      const page = await query.get();
      for (const doc of page.docs) await process(doc.id);
      scannedAll = page.size < slots;
      cursor = page.docs.at(-1)?.id ?? cursor;
    }
    const complete = scannedAll && failed.length === 0;
    const state: Data = {scheduledAt: Timestamp.fromDate(scheduledAt), updatedAt: Timestamp.fromDate(this.now()),
      retryIds: [...new Set(failed)], complete, scannedAll, attemptId, leaseUntilMs: 0};
    if (cursor) state.cursor = cursor;
    await this.db.runTransaction(async (tx) => {
      if ((await tx.get(progressRef)).data()?.attemptId !== attemptId) throw new Error('Weekly run lease changed');
      tx.set(progressRef, state);
    });
    return written;
  }

  /** Uses the original schedule date so a delayed batch never switches to a different week. */
  async resumePending(): Promise<number> {
    const pending = await this.db.collection('weeklyInsightRuns').where('complete', '==', false)
      .orderBy('updatedAt').limit(1).get();
    const scheduledAt = pending.docs[0]?.data().scheduledAt;
    return scheduledAt instanceof Timestamp ? this.run(scheduledAt.toDate()) : 0;
  }
}
