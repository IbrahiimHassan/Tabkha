import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {getMessaging} from 'firebase-admin/messaging';
import {logger} from 'firebase-functions';
import {setGlobalOptions} from 'firebase-functions/v2';
import {CallableRequest, HttpsError, onCall, onRequest} from 'firebase-functions/v2/https';
import {onDocumentCreated, onDocumentUpdated} from 'firebase-functions/v2/firestore';
import {PAYMOB_ENABLED, paymobConfig, paymobHmacSecret, paymobSecret, REGION} from './config';
import {object} from './checkout/domain';
import {CheckoutService} from './checkout/service';
import {OrderStatusService} from './orders/service';
import {OrderEventService} from './orders/events';
import {verifyTransactionHmac} from './payments/hmac';
import {createIntention} from './payments/paymob';

initializeApp();
setGlobalOptions({region: REGION, minInstances: 0, maxInstances: 1,
  memory: '256MiB', cpu: 'gcf_gen1', concurrency: 1, timeoutSeconds: 30});
const checkout = new CheckoutService(getFirestore());
const orders = new OrderStatusService(getFirestore());
const orderEvents = new OrderEventService(getFirestore(), getMessaging());

export const onOrderCreate = onDocumentCreated({document: 'orders/{orderId}', retry: true}, async (event) => {
  if (event.data) await orderEvents.created(event.id, event.params.orderId, event.data.data());
});
export const onOrderStatusChange = onDocumentUpdated({document: 'orders/{orderId}', retry: true}, async (event) => {
  if (event.data) await orderEvents.changed(event.id, event.params.orderId,
    event.data.before.data(), event.data.after.data());
});

function uid(request: CallableRequest): string {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to continue.');
  return request.auth.uid;
}

export const quoteCheckout = onCall((request) => checkout.quote(uid(request), request.data));
export const placeCashOrder = onCall((request) => checkout.cash(uid(request), request.data));
export const getCheckoutStatus = onCall((request) => checkout.status(uid(request), request.data));
// Keep Cloud Run invocation public: Firebase ID tokens are checked here,
// with ownership and kitchen verification enforced inside orders.update.
export const updateOrderStatus = onCall((request) => orders.update(uid(request), request.data));

export const createPaymobIntention = onCall({secrets: paymobSecret ? [paymobSecret] : []}, async (request) => {
  const customerId = uid(request);
  if (!PAYMOB_ENABLED) throw new HttpsError('failed-precondition', 'Paymob sandbox has not been configured yet.');
  let config;
  try { config = paymobConfig(); }
  catch { throw new HttpsError('failed-precondition', 'Paymob test credentials are not configured.'); }
  return checkout.intention(customerId, request.auth?.token.email, request.data, config, createIntention);
});

export const paymobWebhook = onRequest({invoker: 'public', cors: false,
  secrets: paymobHmacSecret ? [paymobHmacSecret] : []}, async (req, res) => {
  if (req.method !== 'POST') { res.set('Allow', 'POST').status(405).send('POST required'); return; }
  if (!PAYMOB_ENABLED) { res.status(503).send('Paymob sandbox is not configured'); return; }
  if (req.rawBody.length > 128 * 1024) { res.status(413).send('Payload too large'); return; }
  let obj;
  try { obj = object(object(req.body).obj); }
  catch { res.status(400).send('Invalid callback'); return; }
  if (!verifyTransactionHmac(obj, req.query.hmac, paymobHmacSecret?.value() ?? '')) {
    res.status(401).send('Invalid signature'); return;
  }
  try {
    const result = await checkout.callback(obj);
    res.status(200).json(result);
  } catch (error) {
    const code = error instanceof HttpsError ? error.code : 'internal';
    logger.error('Paymob callback was not processed', {code});
    const status = code === 'permission-denied' ? 403 : code === 'invalid-argument' ? 400 : 503;
    res.status(status).send('Callback could not be processed');
  }
});
