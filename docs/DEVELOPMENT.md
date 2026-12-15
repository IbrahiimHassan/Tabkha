# Tabkha developer guide

[Back to the project README](../README.md). Run, test and deploy notes for the
Flutter + Firebase app: checkout, mock mode, cook orders, tracking, notifications,
Premium, scheduled jobs and the Stitch design review.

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
for local history and tracking. Checkout details are stored alongside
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

Create each test AVD with fresh Android user data. Copying a populated AVD also
copies its Android and Google Play services registration state, which can route
pushes to another copy or invalidate tokens with `UNREGISTERED`. Clearing only
Tabkha's app data does not reset that device state. Create separate AVDs, or use
Device Manager's **Wipe Data** on copied AVDs before installing and signing in
again. Wipe Data resets the whole virtual device, including its other apps.

The backend records delivered cook revenue independently of push success. See
[order trigger contracts and targeted deployment](../functions/README.md#order-notifications-and-delivery-ledger-is-1112).
The cook earnings screen reads these ledger entries (IS-9), as described below.

## Premium, order history and earnings (IS-1, IS-8, IS-9)

Verified cooks can open **Premium plan**, **Earnings** and **Weekly insights**
from the dashboard. **Enable simulated Premium** writes the cook's own
`subscriptions/{uid}` through `setSimulatedPlan` in `europe-west1`, using the
existing `vendorId`, `plan`, `status`, `renewsAt` schema. Simulation has no price,
payment or automatic renewal; cooks can return to Free. Administrator-managed
active Premium subscriptions cannot be overwritten by simulation. Expired plans
lose access to insights. Featured placement is presented as a preview; discovery
ranking is unchanged, matching the separate discovery follow-up in the backlog.

Customers open **Order history** from Home or their profile. **Past orders**
includes delivered, rated, rejected and cancelled orders; **Active** lists ongoing
orders. Each card references the purchased item snapshots, date, final/current
status, payment method and total. Tapping the purchase summary reopens live
tracking, and delivered orders offer the existing rating flow. **Reorder** checks
the current menu, uses current prices, and confirms before replacing a nonempty
cart. Removed/unavailable dishes leave the cart intact. History subscribes
to the signed-in customer's orders, including after reinstall or device changes
in Firebase mode.

Earnings subscribes to the cook's server-written `ledger` documents and shows
gross sales, commission, net earnings and dated entries with order-detail links.
Filters cover this week (Monday onwards), this month, and all time using device
local dates. Revenue is recorded on delivery, using the delivery history time;
rejected/cancelled orders and undelivered orders earn nothing. There are no
withdrawals or payout simulation. Existing delivered orders without ledger
documents are not silently backfilled.

These screens include loading, error/retry and empty states, Arabic/RTL and large
text. Account changes dispose the previous user's subscriptions. Mock mode uses
the same screens with in-memory plans, instant reports from local orders and ledger
entries recognized from locally saved delivered orders; Premium changes reset on
restart. Mock reports use device calendar dates; production uses Africa/Cairo.

## Scheduled order cancellation and insights (IS-13, IS-14)

`autoCancelUnansweredOrders` runs every five minutes. It transactionally cancels
orders still `placed` at least 15 minutes after creation, appends a `system`
cancellation to the timeline, and uses the existing status trigger to notify the
customer. Accepted orders survive the sweep. Actual cancellation can therefore
occur between 15 and roughly 20 minutes after placement. Card cancellation does
not initiate a refund; the existing sandbox reconciliation policy still applies.

`weeklyCookInsights` starts Mondays at **09:00 Africa/Cairo**, summarizing the
previous complete Monday–Sunday week. Only verified cooks with current simulated
or active Premium qualify. Each private insight contains a short Gemini summary
and recorded metrics: completed orders, gross sales, best-selling dish and busiest
day. Cancelled/rejected orders do not contribute sales. Empty completed-order
weeks receive an explicit no-data report. Gemini receives aggregated kitchen
metrics without customer contact information. A continuation worker runs every
15 minutes to finish larger batches and retry failures; reports are stored once
per cook/week. Failed model calls remain pending instead of producing invented
AI text. The screen also shows true daily-order bars and top-dish portion shares;
customer sentiment comes from the existing recorded review summary.

Subscribing immediately requests `requestWeeklyInsight`. Opening the insight
screen also requests a current report, so a cook never has to wait for Monday.
This report covers the latest seven Cairo calendar dates up to the request time,
including today's orders. An empty order history receives an immediate no-data
report. Pull to refresh or **Retry** refreshes the report. A six-hour cache avoids
repeated model calls for unchanged metrics; changed own-order metrics invalidate
it immediately. The current report and scheduled weekly history are separate.
Reports sort by actual generation time so a fresh Monday recap can replace an
older instant snapshot. Preparation, service setup, busy, permission, and retry
states are explicit. A failed report never rolls back an activated subscription.

The schedules run on Firebase, including when the app is closed. Mock mode does
not run Scheduler or call Gemini. Deploy the added Functions, Firestore rules and
indexes, and configure Vertex AI access before live acceptance testing; see the
[backend setup and targeted deployment](../functions/README.md). No cloud deployment
is performed by a source-code change.

## Stitch design review

The full `stitch-all` export supplies the screen references. History (20),
Earnings (38), Premium (40) and Weekly Insight (41) follow their proposed layouts.
The follow-up visual pass also aligns Checkout (16), Confirmation (18), Tracking
(19), Cook Orders/Details (30/31) and the foreground notification (09).

Cook navigation consistently exposes Orders, Dishes, Earnings and Profile across
its main destinations. Customer navigation exposes Home, Orders and Profile.
The cook queue has a compact kitchen strip and segmented tabs; details show
available dish photos plus a separate gross/commission/net earnings card. Photos
come from current dish records while names, quantities and prices remain purchase
snapshots. Missing/removed images have an explicit icon fallback.

Tracking uses a photographed kitchen heading with its real verification status,
an active step inset within the timeline, recorded timestamps and a mint payment
summary. The cancellation action sits inside the details card for standard text;
large-text layouts stack actions and totals so they remain readable. Contact,
map and arrival estimates remain absent until dependable data is available.

The notification is a white rounded toast with the Tabkha mark, title, message,
real event time and grab handle. Tapping its body opens the existing authorized
order target. It supports Close, upward swipe and the existing eight-second
expiry. Permission requests, FCM registration and account/deep-link validation
are unchanged. Checkout keeps the actual payment behavior while its address,
summary and header presentation is closer to Stitch. Confirmation has saffron
celebration marks, receipt/status hierarchy, an awaiting-cook panel and clearer
Home/back navigation.

English, Arabic, narrow-width and large-text layouts were rendered during the
visual checks. Variant showcases from the mockups are not simultaneously shown
in the live app. Example amounts, contact details, arrival estimates, refunds,
deposit destinations and AI profit forecasts are never fabricated to fill a card.
The Premium price is illustrative; support and placement remain labeled previews.

The initial older-story audit was read-only. The authorized follow-up has now
addressed the visual gaps below; remaining dependencies are recorded here:

| Story | Stitch screen | Current alignment and remaining differences |
| --- | --- | --- |
| IS-2 Cart | 15 | Existing close adaptation. Generic kitchen icon/address remains; no unsupported ETA or tax-inclusion claim was added. |
| IS-3 Checkout | 16 | Address action, kitchen-summary alignment, profile action and spacing updated. Saved Home/Default address metadata, distance, batch number and illustrated closed-kitchen modal still need supporting behavior/data. Errors remain inline. |
| IS-3 Card payment | 17 | Paymob sandbox, pending/recheck and bank verification intentionally remain. Card animation/form and payment submission are unchanged. |
| IS-4 Confirmation | 18 | Saffron celebration, receipt/status placement, awaiting-cook message and Home/back guidance updated. No unsupported ETA or five-minute response guarantee. |
| IS-5 Cook queue | 30 | Compact kitchen header, segmented tabs, card hierarchy and four-tab navigation updated. Customer identity/contact, response deadline, address and notes are not part of the shared Order read contract. |
| IS-5 Details | 31 | Dish photos, payment/fulfillment presentation and a separate gross/commission/net panel added. No customer/contact/map/ETA fields, payout claim or unsupported rejection-reason input. |
| IS-6 Notifications | 08, 09 | Foreground toast updated to 09. The native permission request still replaces the custom illustrated 08 introduction; permission behavior was not changed. |
| IS-7 Tracking | 19 | Kitchen photo/verified badge, timeline/current-step styling, payment summary, cancellation placement and responsive large-text presentation updated. No invented phone, ETA, rejection reason or future-stage times. |
| IS-10 Status backend | None | No standalone visual design. Existing transactional status changes are unchanged. |
| IS-11 New-order push/live queue | 09, 30 | Uses the updated toast/queue. Trigger, device token and live-list behavior remain unchanged. |
| IS-12 Status push/ledger | 09, 19 | Uses the updated toast/tracking. Status triggers and ledger recognition remain unchanged. |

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
[functions/README.md](../functions/README.md) for endpoint contracts, deployment,
Paymob test credentials, region settings, and current integration limits.
Paymob's test configuration and Secret Manager credentials are set in the current
project. New environments must configure those credentials before card testing.
