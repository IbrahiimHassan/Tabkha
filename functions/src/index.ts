import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {getMessaging} from 'firebase-admin/messaging';
import {logger} from 'firebase-functions';
import {setGlobalOptions} from 'firebase-functions/v2';
import {CallableRequest, HttpsError, onCall, onRequest} from 'firebase-functions/v2/https';
import {onDocumentCreated, onDocumentUpdated} from 'firebase-functions/v2/firestore';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {PAYMOB_ENABLED, paymobConfig, paymobHmacSecret, paymobSecret, REGION} from './config';
import {object} from './checkout/domain';
import {CheckoutService} from './checkout/service';
import {OrderStatusService} from './orders/service';
import {OrderEventService} from './orders/events';
import {AutoCancelService} from './orders/auto_cancel';
import {SubscriptionService} from './subscriptions/service';
import {WeeklyInsightService} from './insights/service';
import {CurrentInsightService} from './insights/current';
import {generateWeeklyText} from './insights/gemini';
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
export const setSimulatedPlan = onCall((request) =>
  new SubscriptionService(getFirestore()).setSimulatedPlan(uid(request), request.data));

export const requestWeeklyInsight = onCall({timeoutSeconds: 90}, async (request) => {
  const vendorId = uid(request);
  try {
    return await new CurrentInsightService(getFirestore(), generateWeeklyText).request(vendorId, request.data);
  } catch (error) {
    if (error instanceof HttpsError) {
      if (!['permission-denied', 'invalid-argument'].includes(error.code)) {
        logger.warn('Instant kitchen insight unavailable', {code: error.code});
      }
      throw error;
    }
    logger.error('Instant kitchen insight failed', {code: error instanceof Error ? error.name : 'unknown'});
    throw new HttpsError('unavailable', 'Your insight could not be generated. Please retry shortly.');
  }
});

export const autoCancelUnansweredOrders = onSchedule({schedule: 'every 5 minutes', timeZone: 'Africa/Cairo',
  timeoutSeconds: 540}, async () => {
  const cancelled = await new AutoCancelService(getFirestore()).run();
  logger.info('Unanswered order sweep completed', {cancelled});
});

export const weeklyCookInsights = onSchedule({schedule: '0 9 * * 1', timeZone: 'Africa/Cairo',
  timeoutSeconds: 540, retryCount: 5, minBackoffSeconds: 120, maxBackoffSeconds: 600,
  maxRetrySeconds: 86400}, async (event) => {
  await new WeeklyInsightService(getFirestore(), generateWeeklyText).run(new Date(event.scheduleTime));
});

export const continueWeeklyCookInsights = onSchedule({schedule: 'every 15 minutes', timeZone: 'Africa/Cairo',
  timeoutSeconds: 540}, async () => {
  await new WeeklyInsightService(getFirestore(), generateWeeklyText).resumePending();
});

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
