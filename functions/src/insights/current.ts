import {createHash, randomUUID} from 'node:crypto';
import {Firestore, Timestamp} from 'firebase-admin/firestore';
import {HttpsError} from 'firebase-functions/v2/https';
import {cairoTime, Data, object} from '../checkout/domain';
import {cairoMidnight, InsightWeek, insightMetrics, premium} from './service';

const CACHE_MS = 6 * 60 * 60 * 1000;
const LEASE_MS = 120000;

/** Seven Cairo calendar dates, including today up to the request time. */
export function currentInsightWindow(now: Date): InsightWeek {
  const firstDay = new Date(`${cairoTime(now).day}T00:00:00Z`);
  firstDay.setUTCDate(firstDay.getUTCDate() - 6);
  const key = firstDay.toISOString().slice(0, 10);
  return {key, weekOf: now, start: cairoMidnight(key), end: new Date(now.getTime() + 1)};
}

export interface CurrentInsightResult {
  status: 'ready' | 'generating';
  insightId: string;
  generated: boolean;
  retryAfterSeconds?: number;
}

/** First-use reports are separate from immutable scheduled weekly history. */
export class CurrentInsightService {
  constructor(private readonly db: Firestore,
    private readonly generate: (metrics: Data, language: string) => Promise<string>,
    private readonly now: () => Date = () => new Date()) {}

  private authorize(user: Data | undefined, vendor: Data | undefined, subscription: Data | undefined): string {
    if (user?.role !== 'cook' || vendor?.isVerified !== true || vendor?.verificationStatus !== 'verified') {
      throw new HttpsError('permission-denied', 'A verified cook account is required.');
    }
    if (!premium(subscription, this.now())) {
      throw new HttpsError('permission-denied', 'Enable Premium to request your kitchen insight.');
    }
    return user.language === 'ar' ? 'ar' : 'en';
  }

  async request(vendorId: string, value: unknown): Promise<CurrentInsightResult> {
    const input = object(value);
    if (input.vendorId !== undefined && input.vendorId !== vendorId) {
      throw new HttpsError('permission-denied', 'The account has changed. Open insights for the current cook.');
    }
    const userRef = this.db.doc(`users/${vendorId}`);
    const vendorRef = this.db.doc(`vendors/${vendorId}`);
    const subscriptionRef = this.db.doc(`subscriptions/${vendorId}`);
    // Fail before reading orders or reserving a model call for ineligible users.
    const eligibility = await this.db.getAll(userRef, vendorRef, subscriptionRef);
    this.authorize(eligibility[0].data(), eligibility[1].data(), eligibility[2].data());

    const now = this.now();
    const window = currentInsightWindow(now);
    const orderSnapshot = await this.db.collection('orders').where('vendorId', '==', vendorId)
      .where('createdAt', '>=', Timestamp.fromDate(window.start))
      .where('createdAt', '<', Timestamp.fromDate(window.end)).limit(5001).get();
    if (orderSnapshot.size > 5000) {
      throw new HttpsError('resource-exhausted', 'This kitchen has too many recent orders for an instant report.');
    }
    const metrics = insightMetrics(orderSnapshot.docs.map((doc) => doc.data()), window);
    const {periodStart: _start, periodEnd: _end, ...stableMetrics} = metrics;
    const id = `${vendorId}_current`;
    const ref = this.db.doc(`insights/${id}`);
    const jobRef = this.db.doc(`insightGenerationJobs/${id}`);
    const attemptId = randomUUID();
    const claimed = await this.db.runTransaction(async (tx) => {
      const [user, vendor, subscription, current, job] = await tx.getAll(
        userRef, vendorRef, subscriptionRef, ref, jobRef);
      const language = this.authorize(user.data(), vendor.data(), subscription.data());
      const fingerprint = createHash('sha256').update(JSON.stringify({version: 1, language, ...stableMetrics})).digest('hex');
      const saved = job.data();
      if (current.exists && saved?.fingerprint === fingerprint &&
          now.getTime() - Number(saved.generatedAtMs ?? 0) < CACHE_MS) {
        return {state: 'ready' as const, language, fingerprint};
      }
      if (Number(saved?.leaseUntilMs ?? 0) > this.now().getTime()) {
        return {state: 'generating' as const, language, fingerprint};
      }
      tx.set(jobRef, {...saved, attemptId, leaseUntilMs: this.now().getTime() + LEASE_MS});
      return {state: 'claimed' as const, language, fingerprint};
    });
    if (claimed.state === 'ready') return {status: 'ready', insightId: id, generated: false};
    if (claimed.state === 'generating') return {status: 'generating', insightId: id, generated: false, retryAfterSeconds: 3};
    try {
      const text = metrics.completedOrders === 0
        ? (claimed.language === 'ar'
          ? 'لا توجد طلبات مكتملة خلال آخر سبعة أيام. بعد إكمال طلباتك ستظهر الأطباق الأكثر مبيعًا وأيام النشاط هنا.'
          : 'No completed orders in the last seven days. Your best-selling dishes and busiest days will appear here after you complete orders.')
        : await this.generate(metrics, claimed.language);
      if (typeof text !== 'string' || !text.trim() || text.length > 1500) throw new Error('Invalid instant insight text');
      await this.db.runTransaction(async (tx) => {
        const [user, vendor, subscription, job] = await tx.getAll(userRef, vendorRef, subscriptionRef, jobRef);
        this.authorize(user.data(), vendor.data(), subscription.data());
        if (job.data()?.attemptId !== attemptId) throw new HttpsError('aborted', 'Another report request is in progress. Retry shortly.');
        const generatedAt = this.now();
        tx.set(ref, {vendorId, weekOf: Timestamp.fromDate(now), text: text.trim(),
          metrics: {...metrics, reportKind: 'instant', generatedAt: generatedAt.toISOString()}});
        tx.set(jobRef, {attemptId, leaseUntilMs: 0, fingerprint: claimed.fingerprint, generatedAtMs: generatedAt.getTime()});
      });
      return {status: 'ready', insightId: id, generated: true};
    } catch (error) {
      await this.db.runTransaction(async (tx) => {
        const job = (await tx.get(jobRef)).data();
        if (job?.attemptId === attemptId) tx.set(jobRef, {...job, leaseUntilMs: 0});
      });
      throw error;
    }
  }
}
