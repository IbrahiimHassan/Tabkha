# Tabkha checkout backend

This codebase is registered in the root `firebase.json`, linked to Firebase project
`tabkha-9f4cd`, and deployed to `europe-west1` using Node.js 22 and second-generation
Functions. It uses no Firebase emulator. Each endpoint has zero minimum instances,
one maximum instance, 256 MiB memory, concurrency 1, and a 30-second timeout.

## Endpoints

| Export | Type | Purpose |
| --- | --- | --- |
| `quoteCheckout` | Authenticated callable | Validate dishes, kitchen, timing and promo; calculate an immutable 10-minute quote |
| `placeCashOrder` | Authenticated callable | Atomically create an order, redeem the promo, and update daily capacity |
| `createPaymobIntention` | Authenticated callable | Request a Paymob sandbox intention from a server-calculated quote |
| `getCheckoutStatus` | Authenticated callable | Return only the signed-in customer's checkout/payment status |
| `paymobWebhook` | HTTP POST | Verify the HMAC and match payment amount, currency, integration and Paymob order before finalizing |

Callable endpoints require Firebase Authentication and a `users/<uid>` document
with `role: "customer"`. The app signs in through Firebase Authentication.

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
groups separately.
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
introducing live payments. No ledger revenue is recognized at checkout; the later
delivered-order function will own that step.

Firestore access rules must keep quotes, gateway mappings, events, payment attempts
and capacity documents server-only, and orders client-read-only. The backend uses
the Admin SDK, so its data validation cannot rely on client security rules.

## Tests

`npm test` compiles the backend and runs Node's test runner. Tests use an in-process
Firestore double; they do not start an emulator, contact Paymob, or write cloud
data. They cover pricing, promo limits, ownership, cutoff/capacity, idempotency,
transaction boundaries, payment result handling and HMAC field ordering/tampering.

The account Functions keep their existing Firestore-emulator tests in
`accounts/test/`. From `functions/accounts/`, run `npm ci` and then `npm test`
with the Firebase CLI on PATH. Account-specific environment settings belong in
`functions/accounts/.env.tabkha-9f4cd`; the existing Paymob settings remain in
`functions/.env.tabkha-9f4cd`.

References: [Firebase callable functions](https://firebase.google.com/docs/functions/callable),
[Firebase secrets](https://firebase.google.com/docs/functions/config-env),
[Paymob intentions](https://developers.paymob.com/paymob-docs/developers/intention-apis/create-intention),
[Paymob callbacks and HMAC](https://developers.paymob.com/paymob-docs/developers/webhook-callbacks-and-hmac/hmac).
