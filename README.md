# Tabkha

Flutter + Firebase mobile app.

## Develop and test checkout

From this directory, run:

```powershell
flutter run
```

Sign in with a registered Firebase customer account. Debug builds provide
**Load test cart** on Home; this also restores the cart after a completed order.
Saved carts remain separate for each customer in Hive, including empty carts.
By default the app uses Firebase Authentication and the deployed checkout
Functions. Simulated payment controls have been removed.

The test cart references actual verified Firestore records:

| Record | ID | Price |
| --- | --- | --- |
| Cook / kitchen | `stitch_om_ahmed` | Om Ahmed |
| Stuffed zucchini | `stitch_zucchini` | 95 EGP |
| Rice pudding | `stitch_rice_pudding` | 80 EGP |

The cart contains one zucchini dish and two puddings, with no promo: 255 EGP for
pickup or 270 EGP for delivery. Choose pickup, or enter a delivery address, then
select **Card** and continue. The app prepares a payment session, then shows its
own card-entry form with an animated card preview. Focusing CVV flips the card
to its back. Card details are sent directly to Paymob over HTTPS; Firebase never
receives them. A bank verification screen opens only if authentication is needed.
The test card is shown in the app: `5123 4567 8901 2346`, expiry `12/30`,
CVV `123` ([Paymob SDK instructions](https://github.com/PaymobAccept/flutter_sdk)).
These are sandbox payments; use test card details only.

The backend calculates prices and waits for the verified Paymob callback before
creating the order. Confirmed orders are cached in the `tabkha_orders` Hive box
for future history and tracking screens. Checkout details are stored alongside
the existing Order map, without changing the shared Order model.

The kitchen and dishes are already seeded in `tabkha-9f4cd`. To recreate missing
fixtures, sign in to the Firebase CLI as the project owner and run:

```powershell
npx --yes --package firebase-tools@15.37.0 --call "node tool/seed_test_vendor.cjs"
```

This one-time script creates the cook's Auth identity, user/kitchen documents and
two dishes, then verifies the IDs and prices. It does not create cook login
credentials. The test kitchen is verified, has a high capacity and closes at
23:59 Cairo time. No extra backend endpoint or Firebase emulator is needed.
Private merchant credentials stay on the backend; card details go to Paymob.

## Optional mock mode for team development

Run the app with seeded, in-memory users and kitchens:

```powershell
flutter run --dart-define=MOCK=true
```

All dummy accounts use `password123`:

| Role | Email |
| --- | --- |
| Customer | `sara@tabkha.test` |
| Second customer | `omar@tabkha.test` |
| Verified cook | `cook@tabkha.test` |
| Pending cook | `pending@tabkha.test` |
| Rejected cook | `rejected@tabkha.test` |
| Suspended cook | `suspended@tabkha.test` |
| Admin | `admin@tabkha.test` |

Mock mode skips Firebase initialization. User and kitchen edits reset on a full
restart; cart and order storage use separate mock Hive boxes. Cash and simulated
card checkout save orders locally, using the same mock cook and dish IDs as
discovery and the cook queue. The checkout and card screens show **Demo checkout**;
no payment or gateway request is made. **Load test cart** uses the mock kitchen,
and older mock carts that referenced the Firebase test kitchen are repaired.

On the same emulator, check out as `sara@tabkha.test`, then sign in as
`cook@tabkha.test` to accept or advance the order. Sign back in as Sara to see the
updated status. Separate mock app installations have separate data; use normal
Firebase mode for live updates between two devices. Use plain `flutter run` with
Firebase accounts for real backend orders and Paymob sandbox payments. Stop and
relaunch the app when switching modes; hot reload does not change the build flag.

## Cook orders (IS-5)

Verified cooks land on a kitchen dashboard with **View orders**. The order queue
has **New**, **Active**, and **Done** tabs, with live counts and order details.
Actions follow the server workflow: accept or reject a new order, start preparing,
mark ready, then either dispatch delivery or confirm pickup, and finally mark
delivered. Rejection requires confirmation. Each request includes the expected
status, and the UI waits for the order stream instead of changing status locally.

To try the UI without Firebase, use mock mode above and sign in as
`cook@tabkha.test` / `password123`. Missing sample records are seeded with a new
pickup, a delivery in preparation, and a completed order, even if the mock order
box already has other orders. Status edits persist in the separate mock Hive box.
**Reload sample orders**, available on Home and the cook dashboard/queue, resets
only those three samples; it keeps customer-created orders. The development
kitchen stays open until 23:59 so its original 17:00 cutoff does not block demos.

In Firebase mode, orders and status actions use `FirebaseOrderRepository` and the
existing `updateOrderStatus` callable in `europe-west1`. Sign in as the verified
cook whose UID owns the orders. The seeded `stitch_om_ahmed` kitchen now supports
Firebase email/password login as `om.ahmed@tabkha.test`. Its generated test
password was supplied separately and is not stored in the repository. The seed
script itself does not configure credentials. Keep this existing UID when testing
its dishes and orders.

The screens follow Stitch Part 4's **30 Incoming Orders** and **31 Order Details**,
with the landing page based on Part 3. They display the shared Order's item
snapshots, payment/fulfillment type, totals, commission and recorded timeline.
Customer contact information, delivery addresses, special notes and dish photos
are not part of the shared Order read contract and are not displayed. Countdown
timers, rejection reasons, refunds and ledger payouts need
their respective backend workflows. Arabic, RTL and large-text layouts are
included.

## Customer tracking (IS-7)

After checkout, **Track order** opens `/orders/<orderId>`. Home also shows links
to the signed-in customer's active orders, so tracking can be reopened after a
restart. The screen follows Stitch **19 Order Tracking**, including pickup and
delivery progress, rejected/cancelled/delivered states, Arabic, RTL and large text.

The production screen subscribes to `FirebaseOrderRepository.watch(orderId)`:
Firestore snapshots update the order and its recorded timeline automatically.
Cancellation is offered only while status is `placed`, requires confirmation,
and calls the existing `updateOrderStatus` callable with `expectedStatus: placed`.
The server resolves a competing cook acceptance. There is no optimistic status
write or local fallback after a failed callable. Only the owning customer sees
the order; switching accounts or leaving tracking disposes the subscription.

In mock mode, sign in as `sara@tabkha.test` / `password123` and open the active
order on Home. The existing mock order seed includes a placed pickup for Sara
and a delivery in progress for `omar@tabkha.test`. Existing mock Hive status edits
are preserved. Normal `flutter run` uses Firebase orders and real authentication.

Progress times come only from `statusHistory`; unrecorded future steps have no
estimated arrival times. Cook profiles are linked when publicly available.
Cook phone numbers, rejection reasons, and the rating action need additional
data/workflows and are not fabricated from the Stitch examples. Cancellation
does not automatically refund card payments. Phone pushes use the separate
IS-11/12 triggers below; the tracking screen continues to use Firestore streams.

## Android notifications (IS-6, IS-11/12)

After deploying the order-event triggers, new orders push to the owning cook and
status changes push to the owning customer. The Android app requests notification
permission and registers the installation with the existing user token array.
Tokens are detached before logout/account replacement; rotation and stale async
results are handled without moving a device to the previous account.

While Tabkha is open, a dismissible banner offers **View**. In the background or
after normal app termination, Android displays the phone notification. Tapping
opens cook order details or customer tracking with Home/Dashboard as the back
destination. Cold-start taps wait for session restoration or sign-in; wrong-user
intents are discarded. Existing kitchen-verification notification taps open the
cook's current verification state. Arabic, RTL and large text are supported.
Permission denial does not prevent checkout or live tracking. Android force-stop
blocks FCM until the app is opened again. iOS setup is outside this feature.

Mock mode uses a no-op notification service and sends no real pushes. Tests inject
messages into the same routing/banner logic. For live acceptance, run Firebase
mode on two Google APIs/Play-enabled Android devices, grant notification
permission, place a fresh order, and test both recipients with the app open,
backgrounded, and normally closed. Check pickup/delivery, rejection/cancellation,
notification taps, logout/login, and one `ledger/{orderId}` after delivery.

The backend records delivered cook revenue independently of push success. See
[order trigger contracts and targeted deployment](functions/README.md#order-notifications-and-delivery-ledger-is-1112).
The earnings screen remains separate IS-9 work.

## Next steps
- Android Firebase options are configured; configure iOS before running on iOS.
- Main's profile, cook onboarding, dish management, Snap & Speak, and push-token
  wiring are included alongside checkout. Their account Functions are in
  `functions/accounts/`, registered as the separate `accounts` codebase.
- Complete a Paymob sandbox transaction on a device to verify card entry, bank authentication, webhook,
  receipt and cart clearing together; automated tests do not contact Paymob.

## Checkout Functions

The TypeScript backend is registered under the `checkout` codebase in
`firebase.json` and linked to project `tabkha-9f4cd`. See
[functions/README.md](functions/README.md) for endpoint contracts, deployment,
Paymob test credentials, region settings, and current integration limits.
Paymob's test configuration and Secret Manager credentials are set in the current
project. New environments must configure those credentials before card testing.
