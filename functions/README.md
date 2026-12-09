# Tabkha checkout and order backend

This codebase is registered in the root `firebase.json`, linked to Firebase project
`tabkha-9f4cd`, and deployed to `europe-west1` using Node.js 22 and second-generation
Functions. The app uses Firebase services; local integration tests use emulators.
Each endpoint has zero minimum instances,
one maximum instance, 256 MiB memory, concurrency 1, and a 30-second timeout.

## Endpoints

| Export | Type | Purpose |
| --- | --- | --- |
| `quoteCheckout` | Authenticated callable | Validate dishes, kitchen, timing and promo; calculate an immutable 10-minute quote |
| `placeCashOrder` | Authenticated callable | Atomically create an order, redeem the promo, and update daily capacity |
| `createPaymobIntention` | Authenticated callable | Request a Paymob sandbox intention from a server-calculated quote |
| `getCheckoutStatus` | Authenticated callable | Return only the signed-in customer's checkout/payment status |
| `updateOrderStatus` | Authenticated callable | Validate ownership, role and workflow; atomically save status and history |
| `paymobWebhook` | HTTP POST | Verify the HMAC and match payment amount, currency, integration and Paymob order before finalizing |

Checkout callables require Firebase Authentication and a `users/<uid>` document
with `role: "customer"`. Order updates permit the owning customer or owning,
verified cook, according to the action. The app signs in through Firebase Authentication.

`updateOrderStatus` needs public HTTP invocation at the Cloud Run layer so mobile
requests reach the callable with their Firebase ID tokens. The Firebase CLI sets
this policy when creating callable functions; later updates preserve it. The
callable still rejects unsigned requests
and enforces order ownership, cook role and kitchen verification before writing.
Requiring Cloud Run IAM authentication causes HTTP 401 before the callable can
check the signed-in user. Kitchen verification belongs on `vendors/<uid>` and
requires both `isVerified: true` and `verificationStatus: "verified"`.

If this service's invocation policy is accidentally removed, restore only its
invoker binding using an authenticated Google Cloud CLI:

```powershell
gcloud run services add-iam-policy-binding updateorderstatus --region=europe-west1 --project=tabkha-9f4cd --member=allUsers --role=roles/run.invoker
```

## Build and deploy

From `functions/`:

```powershell
npm ci
npm test
npm run deploy
```

The root Firebase configuration compiles TypeScript before deployment. The
`checkout` codebase uses `functions/`; the `accounts` codebase uses
`functions/accounts/` with its own package, dependencies and entry point. This
preserves both the checkout/Paymob exports and the account/onboarding/listing
exports from main. `deploy:checkout` and `deploy:paymob` deploy the two checkout
groups separately. `deploy:orders` deploys only `updateOrderStatus`; its order-read
rules also require a separate `firebase deploy --only firestore:rules` from the
project root. Deploy only when the release is ready.
Deploying may enable the Cloud Functions, Cloud Build, Artifact Registry, and
Cloud Run APIs. Firebase project billing must already support Functions.

## Configure Paymob sandbox

The example configuration starts with `PAYMOB_ENABLED=false`. All five functions
can be registered before merchant credentials exist. The Paymob endpoints report
unavailable in this state. The current `tabkha-9f4cd` deployment has its test
configuration enabled and both secrets set.

1. Copy `.env.example` to `.env.tabkha-9f4cd` if that local file does not exist.
2. Fill its public key and card integration ID using the same Paymob **test**
   integration. Keep `PAYMOB_ENABLED=false` until the secrets below are set.
3. From the project root, set each private value through the CLI's private prompt:

```powershell
npx --yes firebase-tools@15.37.0 functions:secrets:set PAYMOB_SECRET_KEY --project tabkha-9f4cd
npx --yes firebase-tools@15.37.0 functions:secrets:set PAYMOB_HMAC_SECRET --project tabkha-9f4cd
```

4. Set `PAYMOB_ENABLED=true` in `.env.tabkha-9f4cd` and run `npm run deploy:paymob`.
   That deployment binds the private secrets to the functions that need them.

The backend accepts test public/secret key prefixes only and requires Paymob's
intention response to identify a test integration. Live payment activation is not
implemented. The notification URL is supplied on every intention:

```text
https://europe-west1-tabkha-9f4cd.cloudfunctions.net/paymobWebhook
```

Private credentials stay in Secret Manager. Never put them in Dart, Hive, Git,
or logs. The short-lived intention client secret is returned only to its owner.
Neither card numbers nor CVVs pass through this backend.

## App contract

First call `quoteCheckout` with IDs and quantities, not trusted prices:

```json
{
  "vendorId": "FIREBASE_COOK_UID",
  "items": [{"dishId": "FIRESTORE_DISH_ID", "quantity": 2}],
  "deliveryMethod": "delivery",
  "address": {"street": "10 Example Street, Cairo", "details": "Floor 2"},
  "promoCode": "WELCOME10",
  "scheduledFor": null
}
```

Its response includes `quoteId`, `expiresAt`, canonical item snapshots and integer
`subtotalCents`, `discountCents`, `deliveryFeeCents`, `commissionCents`, and
`totalCents`. Currency is EGP. Pickup is free; delivery is currently 15 EGP.
Commission is 10% of the subtotal, recorded separately from the customer's total.

Pass `{"quoteId": "..."}` to `placeCashOrder` or `createPaymobIntention`.
Cash returns `orderId`. Paymob returns `paymentAttemptId`, `publicKey`, and
`clientSecret`. The app uses these to retrieve the Intention's sandbox card
payment token from Paymob, then enables its custom Flutter card form. Card data
is submitted directly to Paymob's card API; none is sent to these Functions.
If required, the app opens the bank authentication URL returned by Paymob.
Poll `getCheckoutStatus` with the same quote ID and confirm only when `orderId`
exists. A successful card API response is not proof of a completed server order.

The Flutter caller must use `FirebaseFunctions.instanceFor(region: 'europe-west1')`.
Flutter's Firebase adapter and direct Paymob card adapter are connected in the app.
The app's Intention retrieval and card submission follow the requests in Paymob's
Android SDK 1.10.1, including `payment_keys.card`, the sandbox marker and the
server-priced amount. A timeout after card submission checks the existing
payment instead of submitting again. Card entries and gateway credentials stay
in memory and are never serialized into checkout drafts, Hive, or receipts.
The custom form replaces the standalone native checkout SDK; the existing
five Cloud Functions and their deployment/configuration remain unchanged.
A completed status response additionally
contains the canonical `order` and checkout `details`; order dates and status
history dates use ISO strings, which the Dart adapter converts before parsing.

## Data and consistency

### Order status (IS-10)

The Flutter `OrderRepository` in Firebase mode uses `FirebaseOrderRepository`:
`get`/`watch` read Firestore, customer/vendor streams filter by the owner ID, and
`updateStatus` invokes `updateOrderStatus` in `europe-west1`. Receipt caching
remains separate. There is no local-write fallback for failed status requests.

```dart
await orders.updateStatus(
  order.id,
  OrderStatus.accepted,
  expectedStatus: order.status,
);
```

The callable accepts only the following authoritative inputs:

```json
{"orderId": "ORDER_ID", "status": "accepted", "expectedStatus": "placed"}
```

It reads the order, caller profile and (for cooks) kitchen inside one transaction.
It writes only `status`, `updatedAt`, and an appended `{status, at, by}` history
entry; `at` is server-generated and `by` is the authenticated Firebase UID.
Client-supplied role, verification, actor, timestamp and prices are never trusted.

- The owning customer can cancel only a `placed` order.
- The owning cook must have both `isVerified: true` and
  `verificationStatus: "verified"`. They can accept/reject a placed order, then
  advance `accepted -> preparing -> ready`.
- Delivery continues `ready -> out_for_delivery -> delivered`; pickup continues
  `ready -> picked_up -> delivered`. There are no skipped steps or backwards moves.
- `rejected`, `cancelled`, and `rated` are terminal. `delivered -> rated` is
  reserved for the review workflow and cannot be invoked through this endpoint.
- An identical retry of the last successful transition returns `changed: false`
  without another history entry. Other stale requests fail with
  `failed-precondition`, including the latest status in error details.
- Admins can read orders but have no status override. All direct client order
  writes are denied, including admin writes. Payment and checkout internals stay
  server-only.

Responses are `{orderId, status, changed}`. The UI should use its Firestore stream
for the latest order and refresh after a stale-status error. Unauthenticated,
unauthorized, missing-order and malformed-input requests fail with the standard
callable error codes. Local/mock repositories support the same expected-status
and retry contract but do not implement backend authorization.

Status updates do not refund payments, release capacity, or undo promo usage.
The separate order-event triggers below send notifications and recognize delivered
revenue. A cancelled/rejected card order does not indicate a payment refund.

### Order notifications and delivery ledger (IS-11/12)

`onOrderCreate` listens for new `orders/{orderId}` documents with status `placed`
and notifies the owning cook. `onOrderStatusChange` listens for actual status
changes and notifies the owning customer, including rejection and cancellation.
Both are retry-enabled Firestore triggers in `europe-west1` in the `checkout`
codebase. Notifications do not write to orders or replace Firestore listeners.

The sender reads the existing `users/{uid}.fcmTokens` and `language` fields,
deduplicates tokens, batches at 500 devices, and sends English or Arabic text.
Invalid tokens are pruned in a transaction so concurrent registrations survive.
Notification data uses these string fields:

```json
{"type":"order_status","eventId":"<cloud event id>","recipientId":"<customer uid>","orderId":"<order id>","status":"accepted","occurredAt":"2026-12-06T12:00:00.000Z"}
```

`type` is `order_created` or `order_status`. `occurredAt` comes from the recorded
history entry. Android uses notification-plus-data messages on the
`tabkha_orders` channel, with a stable event notification tag. The app shows a
tappable banner in the foreground and lets Android display background messages.

Server-only `orderNotificationEvents` records use a SHA-256 key of the type and
CloudEvent ID, a two-minute transactional lease, and hashes of completed device
tokens. Completed events are skipped; transient failures retry only devices not
already completed. Missing users/tokens finish without a push. Firestore delivery
is at least once and unordered: a crash between FCM accepting a send and recording
its result can still cause a duplicate. The app suppresses repeated event IDs and
stale foreground statuses; tapping always reads the current order.

When status first reaches `delivered`, the trigger transactionally creates
`ledger/{orderId}` if absent, independently of notification sending. Entries have
`orderId`, `vendorId`, `gross`, `commission`, `net`, and `createdAt`. Amounts are EGP,
calculated in integer cents: gross is the order subtotal, commission is the
stored order commission, and net is gross minus commission. Delivery fees and
promo subsidies do not change this cook ledger. `createdAt` is the delivery
history timestamp. No revenue is recorded for cancelled/rejected orders, and no
old delivered orders are backfilled. Entries are immutable to every client;
only the owning cook and admins may read them. The earnings UI reads this ledger.

Deploy the new triggers and additive ledger/event rules from `functions/`:

```powershell
npm run build
npm run deploy:notifications
```

This targets only `onOrderCreate`, `onOrderStatusChange`, and Firestore rules.
It does not redeploy checkout, Paymob, `updateOrderStatus`, or the accounts
codebase. The runtime service account needs Firestore access and permission to
send FCM messages. Check Cloud Logging for `Order notification processed`, send
failure codes, and invalid-ledger errors; logs contain no device tokens.
Use fresh orders after deployment for acceptance testing. To roll back the new
triggers only, from the repository run:

```powershell
npx --yes firebase-tools@15.37.0 functions:delete onOrderCreate onOrderStatusChange --region europe-west1 --project tabkha-9f4cd --force
```

Ledger entries remain available and existing callable order management continues.

### Checkout records

- `orders/<quoteId>` uses the existing shared Order contract without changing the
  Dart model. The stable ID prevents duplicate order/promo/capacity writes on retry.
- `checkoutDetails/<quoteId>` stores address, delivery time, discount, fee and
  payment reference separately. `scheduledFor` is an ISO string at this boundary;
  the Dart adapter converts it when constructing CheckoutDraft.
- `checkoutQuotes` stores server quotes and checkout state.
- `paymentAttempts`, `paymentEvents`, and `paymobOrders` correlate gateway results.
- `checkoutCapacity/<vendorId>_<Cairo date>` counts ordered dish quantities against
  the kitchen's `dailyCapacity`; cutoff times use Africa/Cairo, including DST.
- Functions recheck prices, kitchen verification, availability, promos and capacity
  before creating an order. Order, promo and capacity writes share a transaction.
- A pending callback does not consume the final event's idempotency key. Duplicate
  final callbacks are ignored after the transaction commits.

The current sandbox implementation checks capacity at finalization; it does not
reserve portions while the customer pays. If availability/prices change after a
confirmed sandbox payment, it retains `requires_review` on the checkout and
payment attempt rather than creating an invalid order or offering another payment.
Capacity reservations and a refund/reconciliation policy are required before
introducing live payments. No ledger revenue is recognized at checkout; the
delivered-order trigger owns that step.

Firestore access rules must keep quotes, gateway mappings, events, payment attempts
and capacity documents server-only, and orders client-read-only. The backend uses
the Admin SDK, so its data validation cannot rely on client security rules.

## Premium simulation, order expiry and weekly insights (IS-1/13/14)

`setSimulatedPlan` is an authenticated callable in `europe-west1`. Send
`{plan: "free" | "premium", vendorId?: "<expected signed-in cook UID>"}`. The
optional `vendorId` rejects a stale request after an account switch. The caller
must have a cook user and kitchen. The returned and stored subscription keeps
the frozen schema: `{vendorId, plan, status: "simulated", renewsAt: null}`.
There is no payment or automatic renewal. Repeated requests are safe. An active
Free account may simulate Premium; managed active Premium requires admin changes.
Rules also allow a cook to create or update only her own simulated subscription,
never `active`, with the same schema checks. Subscriptions are owner/admin-readable.

`autoCancelUnansweredOrders` runs every five minutes. A placed order becomes
eligible 15 minutes after server `createdAt`; normal scheduler timing makes the
visible wait about 15–20 minutes. Each candidate is reread in a transaction,
which competes safely with cook acceptance and customer cancellation. A committed
acceptance is preserved. The system appends a `cancelled` history entry with
`by: "system"` and a server time. Existing status-change triggers notify the
customer. No ledger revenue or automatic card refund is created. A sweep processes
up to 1,000 candidates using paginated queries; later sweeps continue remaining
placed orders. Corrupt histories are skipped.

`weeklyCookInsights` starts each Monday at 09:00 Africa/Cairo. It summarizes the
previous complete local Monday–Sunday week using only each verified Premium
cook's own orders created in that period. Delivered/rated orders contribute to
sales, dish quantities and busiest day; cancelled/rejected orders never add sales.
Best-selling dish ties use dish ID, and busiest-day ties use the earliest date.
`insights/{vendorId}_YYYY-MM-DD` contains only the frozen fields
`{vendorId, weekOf, text, metrics}`. `weekOf` is the UTC Monday calendar date for
stable IDs; `metrics.periodStart/periodEnd` contain the actual Cairo boundaries,
including daylight saving time. The metrics are:

```text
orderCount, completedOrders, cancelledOrders, unitsSold, grossSales,
bestSellingDish, bestSellingQuantity, busiestDay, busiestDayOrders,
periodStart, periodEnd, dailyOrders, topDishes, reportKind, generatedAt
```

Only these aggregates go to Gemini, without customer IDs, addresses or contacts.
Gemini writes a short summary in the cook's saved language. An empty completed
week gets an explicit no-data message without a model request. Model failures
leave no fabricated insight and remain pending for retry. The final transaction
rechecks Premium entitlement and verification so a concurrent downgrade or
suspension prevents publication. Expired subscriptions are ineligible.

### Instant reports after subscribing

`requestWeeklyInsight` is a callable in `europe-west1` with a 90-second timeout.
The app requests it after a simulated Premium upgrade and when opening insights;
the cook does not wait for Monday. Input is `{vendorId: "<expected signed-in uid>"}`.
The authenticated UID owns the request; another vendor ID is rejected. The server
checks the cook role, kitchen verification and current Premium entitlement both
before reading orders and before publishing.

An instant report covers the latest seven Cairo calendar dates, including today
up to the request time. It uses only that cook's own orders and the same completed
order sales rules as scheduled reports. The stable `insights/{uid}_current`
document preserves the four-field Insight schema. Its `weekOf` is the snapshot
time; `metrics.reportKind` is `instant` and `metrics.generatedAt` is ISO time.
Weekly history keeps its existing `{uid}_YYYY-MM-DD` IDs and `reportKind: weekly`.
`dailyOrders` has seven `{date, orders}` items, including zero days; `topDishes`
contains up to five `{dishId, name, quantity}` entries, sorted by quantity.

The callable returns `{status: "ready", insightId, generated}` when the report is
available. An existing in-flight request returns `{status: "generating", insightId,
generated: false, retryAfterSeconds: 3}`. The app can poll briefly, then show retry
if generation has not completed. A two-minute lease prevents duplicate model
calls and recovers from process crashes. Concurrent downgrade/suspension prevents
the final write.

Reports are cached for six hours only while the kitchen metrics and language are
unchanged. New completed orders invalidate the cache immediately, so a first
empty report does not hide subsequent sales. Empty periods get an honest no-data
report without a model call. Model failures release the lease, retain any previous
report and surface an error instead of silently showing an empty feed. Gemini
permission/model setup errors return `failed-precondition`, throttling returns
`resource-exhausted`, and temporary service failures return `unavailable`.

Read-only diagnosis on 9 December 2026 found the weekly functions already active,
but no callable for instant generation. Recent logs contained deployment/startup
entries and no recorded model failure; live Gemini generation was not invoked by
this diagnosis. The new callable and updated scheduled functions must be deployed
before the Firebase app can use the immediate-report path:

```powershell
npm run build
npm run deploy:insights
```

Each invocation attempts at most ten cooks. A server-only `weeklyInsightRuns`
checkpoint is created before work begins. `continueWeeklyCookInsights` runs every
15 minutes to drain incomplete checkpoints using their original schedule date;
progress does not depend on Scheduler's finite retry allowance. Failed cooks
retry while fresh scan slots remain available. Pending weeks rotate by update
time. Run-level leases prevent concurrent cursor changes, and per-cook leases
plus immutable insight IDs prevent duplicate artifacts. A process crash becomes
recoverable after its ten-minute run lease expires. Completed weeks are skipped.

The default Gemini client uses Vertex AI and the runtime service account, with
`GEMINI_MODEL` and `GEMINI_LOCATION` in `functions/.env.<project>` (defaults match
the discovery codebase). Enable the Vertex AI API and grant the service account
Vertex AI User access. Existing discovery/account environment files are separate;
configure the checkout codebase's own values. An optional runtime
`GEMINI_API_KEY` uses the Gemini Developer API instead; keep it private. Tests
inject the model and never contact Gemini.

After reviewing the changes and configuring the runtime, deploy from `functions/`:

```powershell
npm run build
npm run deploy:stories
```

This deploys the five story functions, rules and indexes. Scheduled functions need
Cloud Scheduler/Blaze. The deployment creates the scheduler jobs; no client timer
or open app is required. Existing order notification triggers must also be
deployed to push auto-cancellation updates. Rules make insights read-only to their
Premium owner and admins; lease/checkpoint collections stay inaccessible to clients.

References: [scheduled Firebase functions](https://firebase.google.com/docs/functions/schedule-functions),
[Gemini generateContent](https://ai.google.dev/api/generate-content).

## Tests

`npm test` compiles the backend and runs Node's test runner. Tests use an in-process
Firestore double; they do not start an emulator, contact Paymob, or write cloud
data. They cover pricing, promo limits, ownership, cutoff/capacity, idempotency,
transaction boundaries, payment result handling and HMAC field ordering/tampering.
Order tests cover every status pair for pickup and delivery, role/verification
checks, spoofed input, stale actions, retry history and unauthenticated callables.
Premium story tests additionally cover simulation permissions and account-switch
guards, the exact expiry cutoff and acceptance races, Cairo week/DST boundaries,
private aggregation, empty weeks, model failure/retry, concurrent generation,
concurrent downgrade and durable continuation across more than 60 cooks.
Instant-report tests also cover current-week orders, account spoofing, immediate
empty reports, cache invalidation after new deliveries, duplicate requests,
lease recovery, six-hour refresh, downgrade/suspension races, Cairo's missing
midnight on the spring DST date, Gemini failures and chart aggregates.

From `rules_tests/`, the Premium rules suite can run with:

```powershell
npx --yes firebase-tools@15.37.0 emulators:exec --config ../firebase.json --only firestore --project demo-tabkha "node --test premium.test.mjs"
```

From `rules_tests/`, run `npm ci` once and `npm run test:orders` for order security
rules, real competing transactions, concurrent duplicate actions, and customer/
cook live listeners against the local Firestore emulator. `npm test` there also
runs the existing accounts/dishes/Storage rules suite. These commands use
`demo-tabkha`; the Admin SDK suite refuses to run without an emulator host.

The account Functions keep their existing Firestore-emulator tests in
`accounts/test/`. From `functions/accounts/`, run `npm ci` and then `npm test`
with the Firebase CLI on PATH. Account-specific environment settings belong in
`functions/accounts/.env.tabkha-9f4cd`; the existing Paymob settings remain in
`functions/.env.tabkha-9f4cd`.

References: [Firebase callable functions](https://firebase.google.com/docs/functions/callable),
[Firebase secrets](https://firebase.google.com/docs/functions/config-env),
[Paymob intentions](https://developers.paymob.com/paymob-docs/developers/intention-apis/create-intention),
[Paymob callbacks and HMAC](https://developers.paymob.com/paymob-docs/developers/webhook-callbacks-and-hmac/hmac).
