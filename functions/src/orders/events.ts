import {createHash, randomUUID} from 'node:crypto';
import {Firestore, Timestamp} from 'firebase-admin/firestore';
import {Messaging} from 'firebase-admin/messaging';
import {logger} from 'firebase-functions';
import {Data} from '../checkout/domain';

const LEASE_MS = 120000;
const DEAD = new Set(['messaging/registration-token-not-registered', 'messaging/invalid-registration-token']);
const PERMANENT = new Set([...DEAD, 'messaging/invalid-argument', 'messaging/mismatched-credential']);
const hash = (value: string) => createHash('sha256').update(value).digest('hex');
const tokensOf = (user?: Data): string[] => [...new Set(
  (Array.isArray(user?.fcmTokens) ? user.fcmTokens : []).filter((t): t is string => typeof t === 'string' && !!t),
)];

const TEXT: Record<string, [string, string]> = {
  placed: ['A new order is waiting for your kitchen.', 'يوجد طلب جديد في انتظار مطبخك.'],
  accepted: ['The kitchen accepted your order.', 'وافق المطبخ على طلبك.'],
  preparing: ['Your meal is being prepared.', 'يتم تحضير وجبتك الآن.'],
  ready: ['Your meal is ready.', 'وجبتك جاهزة.'],
  out_for_delivery: ['Your order is on its way.', 'طلبك في الطريق إليك.'],
  picked_up: ['Your order has been collected.', 'تم استلام طلبك من المطبخ.'],
  delivered: ['Your order is complete.', 'تم إكمال طلبك.'],
  rejected: ['The kitchen could not accept your order.', 'لم يتمكن المطبخ من قبول طلبك.'],
  cancelled: ['Your order has been cancelled.', 'تم إلغاء طلبك.'],
  rated: ['Your order review was recorded.', 'تم تسجيل تقييم طلبك.'],
};

function at(value: unknown): Date | null {
  if (!(value instanceof Timestamp)) return null;
  const date = value.toDate();
  return Number.isFinite(date.getTime()) ? date : null;
}

/** Independent of callable writes: retries never change the order or recognize revenue twice. */
export class OrderEventService {
  constructor(private readonly db: Firestore,
    private readonly messaging: Pick<Messaging, 'sendEachForMulticast'>,
    private readonly now: () => Date = () => new Date()) {}

  async created(eventId: string, orderId: string, order: Data): Promise<void> {
    if (order.status !== 'placed') return;
    await this.notify(eventId, orderId, order, 'order_created');
  }

  async changed(eventId: string, orderId: string, before: Data, order: Data): Promise<void> {
    if (before.status === order.status) return;
    if (order.status === 'delivered') await this.recordDelivery(orderId, order);
    await this.notify(eventId, orderId, order, 'order_status');
  }

  async recordDelivery(orderId: string, order: Data): Promise<void> {
    const history = Array.isArray(order.statusHistory) ? order.statusHistory : [];
    const deliveredAt = at(history.find((entry) => entry.status === 'delivered')?.at);
    const gross = typeof order.subtotal === 'number' ? Math.round(order.subtotal * 100) : NaN;
    const commission = typeof order.commission === 'number' ? Math.round(order.commission * 100) : NaN;
    if (!deliveredAt || !Number.isSafeInteger(gross) || !Number.isSafeInteger(commission) ||
        gross < 0 || commission < 0 || commission > gross || typeof order.vendorId !== 'string') {
      logger.error('Invalid delivered order; ledger was not written', {orderId});
      return;
    }
    const ref = this.db.doc(`ledger/${orderId}`);
    await this.db.runTransaction(async (tx) => {
      if ((await tx.get(ref)).exists) return;
      tx.create(ref, {orderId, vendorId: order.vendorId, gross: gross / 100,
        commission: commission / 100, net: (gross - commission) / 100,
        createdAt: Timestamp.fromDate(deliveredAt)});
    });
  }

  private async notify(eventId: string, orderId: string, order: Data,
    type: 'order_created' | 'order_status'): Promise<void> {
    const status = String(order.status);
    const history = Array.isArray(order.statusHistory) ? order.statusHistory : [];
    const occurredAt = at(history.at(-1)?.at);
    const recipientId = type === 'order_created' ? order.vendorId : order.customerId;
    if (!TEXT[status] || !occurredAt || history.at(-1)?.status !== status ||
        typeof recipientId !== 'string' || !recipientId || recipientId.includes('/')) {
      logger.warn('Malformed order notification skipped', {eventId, orderId});
      return;
    }
    const ref = this.db.doc(`orderNotificationEvents/${hash(`${type}:${eventId}`)}`);
    const attemptId = randomUUID();
    const claimed = await this.db.runTransaction(async (tx) => {
      const saved = (await tx.get(ref)).data();
      if (saved?.state === 'complete') return false;
      if (saved?.leaseUntilMs > this.now().getTime()) throw new Error('Notification event is already being processed');
      tx.set(ref, {...saved, eventId, orderId, recipientId, type, status,
        occurredAt: Timestamp.fromDate(occurredAt), attemptId,
        state: 'sending', leaseUntilMs: this.now().getTime() + LEASE_MS,
        completedTokens: saved?.completedTokens ?? []});
      return true;
    });
    if (!claimed) return;
    try {
      const userRef = this.db.doc(`users/${recipientId}`);
      const user = (await userRef.get()).data();
      const saved = (await ref.get()).data()!;
      const completed = new Set<string>(saved.completedTokens);
      const remaining = tokensOf(user).filter((token) => !completed.has(hash(token)));
      const ar = user?.language === 'ar';
      let transient = false;
      for (let start = 0; start < remaining.length; start += 500) {
        const tokens = remaining.slice(start, start + 500);
        const result = await this.messaging.sendEachForMulticast({tokens,
          notification: {
            title: type === 'order_created' ? (ar ? 'طلب جديد' : 'New order') : (ar ? 'تحديث الطلب' : 'Order update'),
            body: TEXT[status][ar ? 1 : 0],
          },
          data: {type, eventId, recipientId, orderId, status, occurredAt: occurredAt.toISOString()},
          android: {priority: 'high', notification: {channelId: 'tabkha_orders',
            icon: 'ic_stat_tabkha', tag: hash(`${type}:${eventId}`)}},
        });
        const dead: string[] = [];
        result.responses.forEach((response, index) => {
          const code = response.error?.code ?? '';
          if (response.success || PERMANENT.has(code)) completed.add(hash(tokens[index]));
          else transient = true;
          if (DEAD.has(code)) dead.push(tokens[index]);
          if (!response.success) logger.warn('Order push send failed', {eventId, orderId, code});
        });
        await this.db.runTransaction(async (tx) => {
          const [event, currentUser] = await tx.getAll(ref, userRef);
          if (event.data()?.attemptId !== attemptId) throw new Error('Notification lease changed');
          tx.update(ref, {completedTokens: [...completed], leaseUntilMs: this.now().getTime() + LEASE_MS});
          // Transactional pruning preserves tokens registered during this send.
          if (dead.length && currentUser.exists) {
            tx.update(userRef, {fcmTokens: tokensOf(currentUser.data()).filter((token) => !dead.includes(token))});
          }
        });
      }
      if (transient) throw new Error('Transient FCM failure; retry remaining tokens');
      await this.finish(ref.path, attemptId, 'complete');
      logger.info('Order notification processed', {eventId, orderId, status, devices: remaining.length});
    } catch (error) {
      await this.finish(ref.path, attemptId, 'retry');
      throw error;
    }
  }

  private async finish(path: string, attemptId: string, state: string): Promise<void> {
    const ref = this.db.doc(path);
    await this.db.runTransaction(async (tx) => {
      if ((await tx.get(ref)).data()?.attemptId === attemptId) {
        tx.update(ref, {state, leaseUntilMs: 0});
      }
    });
  }
}
