import {randomUUID} from 'node:crypto';
import {Firestore, Timestamp, Transaction} from 'firebase-admin/firestore';
import {HttpsError} from 'firebase-functions/v2/https';
import {cairoTime, CheckoutInput, Data, documentId, object, parseCheckout, PricedCheckout, priceCheckout, samePrices} from './domain';

interface QuoteRecord {
  customerId: string;
  checkout: PricedCheckout;
  expiresAtMs: number;
  state: string;
  paymentAttemptId?: string;
  paymentAttempts?: number;
  orderId?: string;
}

export interface GatewayConfig {
  publicKey: string;
  secretKey: string;
  integrationId: number;
  webhookUrl: string;
}

export interface GatewayResult {clientSecret: string; intentionId: string; orderId: number}
export type CreateIntention = (config: GatewayConfig, checkout: PricedCheckout,
  reference: string, customer: Data) => Promise<GatewayResult>;

export class CheckoutService {
  constructor(private readonly db: Firestore, private readonly now: () => Date = () => new Date()) {}

  async customer(uid: string): Promise<Data> {
    const customer = (await this.db.doc(`users/${uid}`).get()).data();
    if (!customer || customer.role !== 'customer') {
      throw new HttpsError('permission-denied', 'A customer account is required.');
    }
    return customer;
  }

  private async priced(tx: Transaction, input: CheckoutInput, now: Date) {
    const day = cairoTime(input.scheduledFor ? new Date(input.scheduledFor) : now).day;
    const capacityRef = this.db.doc(`checkoutCapacity/${input.vendorId}_${day}`);
    const refs = [this.db.doc(`vendors/${input.vendorId}`),
      ...input.items.map((item) => this.db.doc(`dishes/${item.dishId}`)), capacityRef];
    if (input.promoCode) refs.push(this.db.doc(`promoCodes/${input.promoCode}`));
    const docs = await tx.getAll(...refs);
    const capacity = docs[1 + input.items.length].data();
    const bookedUnits = Number(capacity?.bookedUnits ?? 0);
    if (!Number.isSafeInteger(bookedUnits) || bookedUnits < 0) throw new HttpsError('internal', 'Invalid kitchen capacity data.');
    const promo = input.promoCode ? docs[docs.length - 1].data() : undefined;
    const checkout = priceCheckout(input, docs[0].data(),
      docs.slice(1, 1 + input.items.length).map((doc) => doc.data()), promo, now, bookedUnits);
    return {checkout, capacityRef, bookedUnits, promo};
  }

  async quote(uid: string, data: unknown) {
    await this.customer(uid);
    const now = this.now();
    const input = parseCheckout(data, now);
    const ref = this.db.collection('checkoutQuotes').doc();
    const checkout = await this.db.runTransaction(async (tx) => {
      const priced = await this.priced(tx, input, now);
      tx.create(ref, {customerId: uid, checkout: priced.checkout, state: 'quoted',
        createdAt: Timestamp.fromDate(now), expiresAtMs: now.getTime() + 10 * 60000});
      return priced.checkout;
    });
    return {quoteId: ref.id, expiresAt: new Date(now.getTime() + 10 * 60000).toISOString(), ...checkout};
  }

  private async ownedQuote(tx: Transaction, uid: string, quoteId: string): Promise<QuoteRecord> {
    const data = (await tx.get(this.db.doc(`checkoutQuotes/${quoteId}`))).data();
    if (!data || data.customerId !== uid) throw new HttpsError('not-found', 'Checkout not found.');
    return data as QuoteRecord;
  }

  private async finalize(tx: Transaction, uid: string, quoteId: string, paymentMethod: 'cash' | 'card', paymentReference: string | null) {
    const record = await this.ownedQuote(tx, uid, quoteId);
    const orderRef = this.db.doc(`orders/${quoteId}`);
    const existing = await tx.get(orderRef);
    if (existing.exists) {
      if (existing.data()!.paymentMethod !== paymentMethod) {
        throw new HttpsError('failed-precondition', 'This checkout already used another payment method.');
      }
      return {orderId: quoteId, status: 'placed'};
    }
    const now = this.now();
    if (paymentMethod === 'cash' && (record.expiresAtMs <= now.getTime() ||
        !['quoted', 'creation_failed', 'payment_failed'].includes(record.state))) {
      throw new HttpsError('failed-precondition', 'Refresh checkout before placing this order.');
    }
    const current = await this.priced(tx, record.checkout.input, now);
    if (!samePrices(current.checkout, record.checkout)) {
      throw new HttpsError('failed-precondition', 'Prices have changed. Refresh checkout.');
    }
    const checkout = current.checkout;
    const at = Timestamp.fromDate(now);
    tx.create(orderRef, {id: quoteId, customerId: uid, vendorId: checkout.input.vendorId,
      items: checkout.items, subtotal: checkout.subtotalCents / 100,
      commission: checkout.commissionCents / 100, total: checkout.totalCents / 100,
      promoCode: checkout.input.promoCode, paymentMethod,
      deliveryType: checkout.input.deliveryMethod, status: 'placed',
      statusHistory: [{status: 'placed', at, by: uid}], createdAt: at, updatedAt: at});
    tx.create(this.db.doc(`checkoutDetails/${quoteId}`), {
      customerId: uid, vendorId: checkout.input.vendorId, kitchenName: checkout.kitchenName,
      draft: {deliveryMethod: checkout.input.deliveryMethod, paymentMethod,
        address: checkout.input.address, scheduledFor: checkout.input.scheduledFor},
      discountCents: checkout.discountCents, deliveryFeeCents: checkout.deliveryFeeCents,
      paymentReference, currency: 'EGP', paymentMode: paymentMethod === 'card' ? 'sandbox' : 'cash',
    });
    tx.set(current.capacityRef, {vendorId: checkout.input.vendorId, day: checkout.serviceDay,
      bookedUnits: current.bookedUnits + checkout.capacityUnits});
    if (checkout.input.promoCode) {
      tx.update(this.db.doc(`promoCodes/${checkout.input.promoCode}`),
        {usedCount: Number(current.promo!.usedCount) + 1});
    }
    tx.update(this.db.doc(`checkoutQuotes/${quoteId}`), {state: 'completed', orderId: quoteId});
    return {orderId: quoteId, status: 'placed'};
  }

  async cash(uid: string, data: unknown) {
    await this.customer(uid);
    const quoteId = documentId(object(data).quoteId);
    return this.db.runTransaction((tx) => this.finalize(tx, uid, quoteId, 'cash', null));
  }

  async status(uid: string, data: unknown) {
    await this.customer(uid);
    const quoteId = documentId(object(data).quoteId);
    const record = (await this.db.doc(`checkoutQuotes/${quoteId}`).get()).data();
    if (!record || record.customerId !== uid) throw new HttpsError('not-found', 'Checkout not found.');
    let receipt = {};
    if (record.orderId) {
      const [orderDoc, detailsDoc] = await this.db.getAll(
        this.db.doc(`orders/${record.orderId}`), this.db.doc(`checkoutDetails/${record.orderId}`));
      const order = orderDoc.data();
      if (order && order.customerId === uid) {
        receipt = {order: {...order, createdAt: order.createdAt.toDate().toISOString(),
          updatedAt: order.updatedAt.toDate().toISOString(),
          statusHistory: order.statusHistory.map((entry: {at: Timestamp; status: string; by: string}) =>
            ({...entry, at: entry.at.toDate().toISOString()}))}, details: detailsDoc.data()};
      }
    }
    return {quoteId, state: record.state, orderId: record.orderId ?? null,
      paymentStatus: record.paymentStatus ?? null, ...receipt};
  }

  async intention(uid: string, email: string | undefined, data: unknown, config: GatewayConfig, create: CreateIntention) {
    const customer = await this.customer(uid);
    const quoteId = documentId(object(data).quoteId);
    const claim = await this.db.runTransaction(async (tx) => {
      const record = await this.ownedQuote(tx, uid, quoteId);
      if (record.orderId) return {orderId: record.orderId};
      if (record.state === 'requires_review') throw new HttpsError('failed-precondition', 'This payment needs review before continuing.');
      const now = this.now();
      if (record.expiresAtMs <= now.getTime()) throw new HttpsError('failed-precondition', 'Checkout has expired.');
      if (record.state === 'awaiting_payment' && record.paymentAttemptId) {
        const attempt = (await tx.get(this.db.doc(`paymentAttempts/${record.paymentAttemptId}`))).data()!;
        return {paymentAttemptId: record.paymentAttemptId, publicKey: attempt.publicKey as string,
          clientSecret: attempt.clientSecret as string};
      }
      if (record.state === 'creating_payment') throw new HttpsError('aborted', 'Payment is being prepared. Try again shortly.');
      if (Number(record.paymentAttempts ?? 0) >= 3) throw new HttpsError('resource-exhausted', 'Refresh checkout before retrying payment.');
      const current = await this.priced(tx, record.checkout.input, now);
      if (!samePrices(current.checkout, record.checkout) || current.checkout.totalCents < 1) {
        throw new HttpsError('failed-precondition', 'Refresh checkout before paying.');
      }
      const paymentAttemptId = randomUUID();
      tx.create(this.db.doc(`paymentAttempts/${paymentAttemptId}`), {customerId: uid, quoteId,
        amountCents: current.checkout.totalCents, currency: 'EGP', status: 'creating',
        mode: 'sandbox', integrationId: config.integrationId, createdAt: Timestamp.fromDate(now)});
      tx.update(this.db.doc(`checkoutQuotes/${quoteId}`), {state: 'creating_payment', paymentAttemptId,
        paymentAttempts: Number(record.paymentAttempts ?? 0) + 1});
      return {paymentAttemptId, checkout: current.checkout};
    });
    if (!('checkout' in claim) || !claim.checkout) return claim;
    try {
      const result = await create(config, claim.checkout, claim.paymentAttemptId!, {...customer, email});
      const batch = this.db.batch();
      batch.update(this.db.doc(`paymentAttempts/${claim.paymentAttemptId}`), {status: 'awaiting_payment',
        publicKey: config.publicKey, clientSecret: result.clientSecret,
        paymobOrderId: result.orderId, paymobIntentionId: result.intentionId});
      batch.create(this.db.doc(`paymobOrders/${result.orderId}`), {quoteId, paymentAttemptId: claim.paymentAttemptId});
      batch.update(this.db.doc(`checkoutQuotes/${quoteId}`), {state: 'awaiting_payment'});
      await batch.commit();
      return {paymentAttemptId: claim.paymentAttemptId, publicKey: config.publicKey, clientSecret: result.clientSecret};
    } catch {
      const batch = this.db.batch();
      batch.update(this.db.doc(`paymentAttempts/${claim.paymentAttemptId}`), {status: 'creation_failed'});
      batch.update(this.db.doc(`checkoutQuotes/${quoteId}`), {state: 'creation_failed'});
      await batch.commit();
      throw new HttpsError('unavailable', 'Payment could not be prepared. Please retry.');
    }
  }

  // Called only after the HTTP handler has authenticated the callback's HMAC.
  async callback(obj: Data) {
    const gatewayOrderId = object(obj.order).id;
    const transactionId = obj.id;
    if (!Number.isSafeInteger(gatewayOrderId) || !Number.isSafeInteger(transactionId)) {
      throw new HttpsError('invalid-argument', 'Invalid transaction reference.');
    }
    return this.db.runTransaction(async (tx) => {
      const mapping = (await tx.get(this.db.doc(`paymobOrders/${gatewayOrderId}`))).data();
      if (!mapping) throw new HttpsError('unavailable', 'Payment mapping is not ready.');
      const quoteId = documentId(mapping.quoteId);
      const attemptRef = this.db.doc(`paymentAttempts/${documentId(mapping.paymentAttemptId)}`);
      const attempt = (await tx.get(attemptRef)).data();
      const eventRef = this.db.doc(`paymentEvents/${transactionId}`);
      const event = await tx.get(eventRef);
      if (!attempt || attempt.mode !== 'sandbox' || attempt.paymobOrderId !== gatewayOrderId ||
          attempt.integrationId !== obj.integration_id || attempt.amountCents !== obj.amount_cents ||
          obj.currency !== 'EGP' || obj.is_live === true || object(obj.source_data).type !== 'card') {
        throw new HttpsError('permission-denied', 'Payment does not match the checkout.');
      }
      if (event.exists) return {received: true};
      const quoteRef = this.db.doc(`checkoutQuotes/${quoteId}`);
      if (attempt.status === 'approved' || attempt.status === 'requires_review') return {received: true};
      if (obj.pending === true) return {received: true};
      let outcome: string = 'declined';
      if (obj.success === true && obj.error_occured === false && obj.is_refunded === false &&
          obj.is_voided === false && obj.is_auth === false && obj.is_standalone_payment === true) {
        try {
          await this.finalize(tx, String(attempt.customerId), quoteId, 'card', String(transactionId));
          outcome = 'approved';
        } catch (error) {
          if (!(error instanceof HttpsError) || !['failed-precondition', 'resource-exhausted'].includes(error.code)) throw error;
          // Never lose a confirmed sandbox payment when availability changed.
          outcome = 'requires_review';
        }
      }
      tx.create(eventRef, {paymentAttemptId: mapping.paymentAttemptId, quoteId,
        transactionId, outcome, receivedAt: Timestamp.fromDate(this.now())});
      tx.update(attemptRef, {status: outcome, transactionId});
      tx.update(quoteRef, {paymentStatus: outcome,
        ...(outcome === 'approved' ? {} : {state: outcome === 'requires_review' ? 'requires_review' : 'payment_failed'})});
      return {received: true};
    });
  }
}
