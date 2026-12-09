import {Firestore} from 'firebase-admin/firestore';
import {HttpsError} from 'firebase-functions/v2/https';
import {object} from '../checkout/domain';

/** Simulates a cook's upgrade; it never starts a payment or subscription renewal. */
export class SubscriptionService {
  constructor(private readonly db: Firestore) {}

  async setSimulatedPlan(uid: string, value: unknown) {
    const input = object(value);
    if (input.vendorId !== undefined && input.vendorId !== uid) {
      throw new HttpsError('permission-denied', 'The account has changed. Open the plan for the current cook.');
    }
    if (!['free', 'premium'].includes(String(input.plan)) || typeof input.plan !== 'string') {
      throw new HttpsError('invalid-argument', 'Choose Free or Premium.');
    }
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`subscriptions/${uid}`);
      const [user, vendor, subscription] = await tx.getAll(
        this.db.doc(`users/${uid}`), this.db.doc(`vendors/${uid}`), ref);
      if (user.data()?.role !== 'cook' || !vendor.exists) {
        throw new HttpsError('permission-denied', 'A cook account and kitchen are required.');
      }
      const current = subscription.data();
      if (current?.status === 'active' && current.plan === 'premium') {
        throw new HttpsError('failed-precondition', 'An active Premium subscription is managed by an administrator.');
      }
      const result = {vendorId: uid, plan: input.plan, status: 'simulated', renewsAt: null};
      tx.set(ref, result);
      return result;
    });
  }
}
