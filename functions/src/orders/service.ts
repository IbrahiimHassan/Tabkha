import {Firestore, Timestamp} from 'firebase-admin/firestore';
import {HttpsError} from 'firebase-functions/v2/https';
import {documentId, object} from '../checkout/domain';

const statuses = ['placed', 'accepted', 'preparing', 'ready', 'out_for_delivery',
  'picked_up', 'delivered', 'rated', 'rejected', 'cancelled'] as const;
type OrderStatus = typeof statuses[number];

function status(value: unknown): OrderStatus {
  if (typeof value !== 'string' || !statuses.includes(value as OrderStatus)) {
    throw new HttpsError('invalid-argument', 'Invalid order status.');
  }
  return value as OrderStatus;
}

function canTransition(from: OrderStatus, to: OrderStatus, deliveryType: unknown): boolean {
  switch (from) {
    case 'placed': return ['accepted', 'rejected', 'cancelled'].includes(to);
    case 'accepted': return to === 'preparing';
    case 'preparing': return to === 'ready';
    case 'ready': return to === (deliveryType === 'delivery' ? 'out_for_delivery' : 'picked_up');
    case 'out_for_delivery': return deliveryType === 'delivery' && to === 'delivered';
    case 'picked_up': return deliveryType === 'pickup' && to === 'delivered';
    // Rating belongs to the review workflow, which must verify a review exists.
    default: return false;
  }
}

/** IS-10: the only client-invoked writer of an existing order's status. */
export class OrderStatusService {
  constructor(private readonly db: Firestore, private readonly now: () => Date = () => new Date()) {}

  async update(uid: string, value: unknown) {
    const input = object(value);
    const orderId = documentId(input.orderId);
    const next = status(input.status);
    const expected = status(input.expectedStatus);

    return this.db.runTransaction(async (tx) => {
      const orderRef = this.db.doc(`orders/${orderId}`);
      const [orderDoc, userDoc] = await tx.getAll(orderRef, this.db.doc(`users/${uid}`));
      const order = orderDoc.data();
      const user = userDoc.data();
      if (!order) throw new HttpsError('not-found', 'Order not found.');

      if (user?.role === 'customer' && order.customerId === uid) {
        if (expected !== 'placed' || next !== 'cancelled') {
          throw new HttpsError('permission-denied', 'You can only cancel your own placed order.');
        }
      } else if (user?.role === 'cook' && order.vendorId === uid) {
        const vendor = (await tx.get(this.db.doc(`vendors/${uid}`))).data();
        if (vendor?.isVerified !== true || vendor.verificationStatus !== 'verified') {
          throw new HttpsError('permission-denied', 'A verified kitchen is required to manage orders.');
        }
        if (next === 'cancelled' || next === 'rated') {
          throw new HttpsError('permission-denied', 'This action is not available to cooks.');
        }
      } else {
        throw new HttpsError('permission-denied', 'You cannot manage this order.');
      }

      if (!['pickup', 'delivery'].includes(order.deliveryType) ||
          !canTransition(expected, next, order.deliveryType)) {
        throw new HttpsError('failed-precondition', 'This order status transition is not allowed.');
      }

      const history = order.statusHistory;
      if (!Array.isArray(history) || history.length === 0 || history.at(-1)?.status !== order.status) {
        throw new HttpsError('failed-precondition', 'The order status history is inconsistent.');
      }

      if (order.status !== expected) {
        // The graph never revisits a status, so the last two history entries
        // identify a retry of this same actor's successful transition.
        if (order.status === next && history.at(-1)?.by === uid && history.at(-2)?.status === expected) {
          return {orderId, status: next, changed: false};
        }
        throw new HttpsError('failed-precondition', 'The order has changed. Refresh it before trying again.',
          {status: order.status});
      }

      // Both the timestamp and actor come from the server, never the payload.
      const at = Timestamp.fromDate(this.now());
      tx.update(orderRef, {
        status: next,
        updatedAt: at,
        statusHistory: [...history, {status: next, at, by: uid}],
      });
      return {orderId, status: next, changed: true};
    });
  }
}
