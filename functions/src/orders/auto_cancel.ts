import {FieldPath, Firestore, Timestamp} from 'firebase-admin/firestore';

export const UNANSWERED_ORDER_MS = 15 * 60 * 1000;

/** Rechecks every candidate in a transaction, so an acceptance always wins once committed. */
export class AutoCancelService {
  constructor(private readonly db: Firestore, private readonly now: () => Date = () => new Date()) {}

  async cancel(orderId: string): Promise<boolean> {
    const now = this.now();
    return this.db.runTransaction(async (tx) => {
      const ref = this.db.doc(`orders/${orderId}`);
      const order = (await tx.get(ref)).data();
      const history = order?.statusHistory;
      if (order?.status !== 'placed' || !(order.createdAt instanceof Timestamp) ||
          order.createdAt.toMillis() > now.getTime() - UNANSWERED_ORDER_MS ||
          !Array.isArray(history) || history.at(-1)?.status !== 'placed') return false;
      const at = Timestamp.fromDate(now);
      tx.update(ref, {status: 'cancelled', updatedAt: at,
        statusHistory: [...history, {status: 'cancelled', at, by: 'system'}]});
      return true;
    });
  }

  async run(): Promise<number> {
    const cutoff = Timestamp.fromMillis(this.now().getTime() - UNANSWERED_ORDER_MS);
    // Document-id pagination also advances past malformed records without starving newer orders.
    let cursor: string | undefined;
    let cancelled = 0;
    for (let page = 0; page < 10; page++) {
      let query = this.db.collection('orders').where('status', '==', 'placed')
        .where('createdAt', '<=', cutoff).orderBy('createdAt').orderBy(FieldPath.documentId()).limit(100);
      if (cursor) query = query.startAfter(await this.db.doc(`orders/${cursor}`).get());
      const snapshot = await query.get();
      for (const doc of snapshot.docs) if (await this.cancel(doc.id)) cancelled++;
      if (snapshot.size < 100) break;
      cursor = snapshot.docs.at(-1)!.id;
    }
    return cancelled;
  }
}
