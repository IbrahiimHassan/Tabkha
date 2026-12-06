# Tabkha order workflow handoff

Continuation: the Android notification and delivery-ledger implementation below
supersedes this original snapshot's IS-6/11/12 remaining-work notes. See the
**Android notifications continuation** section at the end for current validation
and deployment status.

Updated 6 December 2026, Africa/Cairo.

Cook order management, customer tracking, and mock checkout are implemented.
Firebase cook login works, and the user has confirmed that accepting
and advancing real orders now works. The final blocker was a Cloud Run invocation
policy that rejected requests before the order function could execute; that live
policy has been repaired.

## Repository state

The workspace is `C:\Uni Stuff\Mobile Development`; the Flutter repository is its
`Tabkha` subdirectory. The shell is PowerShell.

At the final inspection during handoff creation, local `main` points to
`9722bf2`, and the implementation changes are staged. Earlier in the session,
the work was committed as the two feature commits below; local `main` briefly
pointed to `b46e8dc` before returning to the baseline while this handoff was being
written. The feature branches still provide the reference commits. This handoff
is a new, unstaged file.

No branch, index, or commit operations were performed to create the handoff.
Recheck `git status -sb`, `git branch -vv`, and `git diff --cached --stat` before
committing or publishing; do not assume the staged changes still need to be
reimplemented. No fetch was performed to refresh remote references.

| Commit | Work |
| --- | --- |
| `9722bf2` | Initial main baseline reviewed in this session, merge of PR 6 |
| `4360bdf` | Cook dashboard, incoming orders, details, and status actions |
| `b46e8dc` | Customer tracking, mock checkout, authentication error fixes, tests, and documentation |

The feature branches `feature/cook-order-management` and
`feature/cust-order-tracking` point to `4360bdf` and `b46e8dc`, respectively.
`devtools_options.yaml` was included in `b46e8dc` and is staged again; it is a
DevTools settings file, not part of the order implementation.

The initial review covered main's existing discovery/admin work and the available
dependencies for Islam's stories. Those existing features, including onboarding,
dish management, Snap & Speak, checkout, and the separate account Functions
codebase, were retained.

## User stories and delivered behavior

The descriptions below summarize the implemented scope. The original backlog is
[Tabkha_User_Stories_Backlog.xlsx](../Tabkha_User_Stories_Backlog.xlsx).

### Cook order management

IS-5: As a verified cook, I can see orders for my kitchen, accept or reject new
orders, and advance accepted orders through preparation and fulfillment.

Implemented behavior:

- Verified cooks land on a kitchen dashboard with a live new-order count.
- **View orders** opens **New**, **Active**, and **Done** tabs with live counts.
- Cards and details show item snapshots, payment and fulfillment type, totals,
  commission, and the recorded status timeline.
- Rejection requires confirmation. Buttons reflect the current status and the
  pickup or delivery workflow.
- Requests disable duplicate taps, include the expected current status, and show
  useful failure/retry messages. A Firestore update confirms the new status.
- Losing kitchen verification removes access to the cook queue. Controllers stop
  old subscriptions and ignore late results when the session changes.
- English, Arabic, RTL, and large-text layouts are covered.

### Customer order tracking

IS-7: As a customer, I can reopen my order and see the cook's status updates while
the tracking screen is open.

Implemented behavior:

- **Track order** on the checkout receipt opens `/orders/<orderId>`.
- Home shows active orders belonging to the signed-in customer. The screenshot's
  **Your active order** card was added in this work, in `b46e8dc`.
- The tracking screen shows the order summary, pickup/delivery progress, and
  recorded timeline, including rejected, cancelled, and delivered states.
- A customer can cancel their own `placed` order after confirmation. Acceptance
  racing with cancellation is resolved by the backend transaction.
- Missing and foreign orders use an unavailable state. Account changes remove
  the previous customer's order, and leaving tracking disposes its subscription.
- Public cook profiles are linked when available. English, Arabic, RTL, and
  large text are supported.

### Shared order backend

Both stories use the existing IS-10 status service. Firebase mode uses
`FirebaseOrderRepository`, not a local order repository for authoritative reads
or status changes. Local receipt caching remains separate.

`updateOrderStatus` accepts `orderId`, `status`, and `expectedStatus`. The server
derives the actor from Firebase Authentication. Client-provided actor IDs, roles,
verification flags, timestamps, or prices cannot grant permission.

Inside a Firestore transaction, the service checks ownership, role, kitchen
verification, valid transitions, current status, and status history. It changes
only `status`, `updatedAt`, and an appended `{status, at, by}` history entry.
Identical retries of the last successful action do not duplicate history.

```text
placed -> accepted -> preparing -> ready
                                  | delivery -> out_for_delivery -> delivered
                                  | pickup   -> picked_up        -> delivered

placed -> rejected   (owning verified cook)
placed -> cancelled  (owning customer)
```

Cooks cannot cancel or rate orders. Rating after delivery belongs to the review
workflow. Admins can read orders but have no status override. Firestore rules
deny direct client creation, modification, and deletion of orders.

## Stitch references

The UI adapts the existing Flutter components and shared Order contract to these
local exports:

| Feature | Reference |
| --- | --- |
| Kitchen landing/dashboard | [Part 3 design](../stitch-part3/DESIGN.md) and [screen](../stitch-part3/screen.png) |
| Cook order queue | [Part 4 screen 30 Incoming Orders](../stitch-part4/stitch_tabkha_food_app_ui/30_incoming_orders/screen.png) |
| Cook order details | [Part 4 screen 31 Order Details](../stitch-part4/stitch_tabkha_food_app_ui/31_order_details/screen.png) |
| Customer tracking | [Part 1 screen 19 Order Tracking](../stitch-part1/19_order_tracking/screen.png) |

Each export also has `code.html`. Part 4 was used after the user supplied it.
The customer Home tracking card connects the implemented tracking screen to the
existing Home layout.

The designs contain examples that need additional data or workflows. The current
Order read contract does not provide customer contact details, delivery addresses,
special notes, or dish photos for these order screens. Countdown timers, invented
arrival estimates, rejection reasons, refund controls, and payout controls were
not populated from design examples. Progress timestamps come from actual history.

## Real time behavior

The app subscribes to Firestore SDK snapshot streams. It does not implement its
own WebSocket server or poll the order status on a timer.

`watch(orderId)` subscribes to the order document. `watchForVendor(uid)` and
`watchForCustomer(uid)` subscribe to queries filtered by the owner ID. The SDK
manages the network connection and delivers document changes to the controllers.
Firestore is the source of truth; the UI does not optimistically overwrite status
or fall back to a local write after a failed callable.

An open customer tracking screen can therefore update after a cook action on
another device. Push notifications for a background or closed app are a separate
workflow; the existing push-token registration does not complete those stories.

## Firebase test setup

| Setting | Value |
| --- | --- |
| Project | `tabkha-9f4cd` |
| Functions region | `europe-west1` |
| Order callable | `updateOrderStatus` |
| Cloud Run service | `updateorderstatus` |
| Android package | `com.tabkha.tabkha` |
| Existing cook UID and vendor ID | `stitch_om_ahmed` |
| Cook email | `om.ahmed@tabkha.test` |

The user explicitly authorized email/password login for the existing cook. Login
was enabled on that same Firebase Auth identity, preserving its kitchen, dishes,
and orders. A generated password was supplied in this conversation and is not
stored in the repository or this handoff. Reuse it or reset the existing account's
password; creating a different UID will not own the existing kitchen's orders.

Required records are:

```text
users/stitch_om_ahmed
  role: "cook"

vendors/stitch_om_ahmed
  isVerified: true
  verificationStatus: "verified"

orders/<orderId>
  vendorId: "stitch_om_ahmed"
  customerId: <the customer who checked out>
```

Verification belongs on the vendor document. The user reported adding an
`isVerified` field while troubleshooting; the latest server check confirmed both
vendor verification fields were already valid. A matching kitchen record alone
does not give another signed-in UID ownership.

Firebase's debug **Load test cart** uses `stitch_zucchini` at 95 EGP and two
`stitch_rice_pudding` items at 80 EGP each: 255 EGP for pickup or 270 EGP for
delivery without a promo. The existing fixture script is
[tool/seed_test_vendor.cjs](tool/seed_test_vendor.cjs); it creates missing fixture
records but does not configure the cook's password.

## Authentication blocker and live repair

The original inline message said a verified kitchen account was required. The
user suspected a null vendor ID. Investigation found a valid vendor ID and a
verified kitchen. Cloud Run logs instead showed HTTP 401 before the function ran:
the service's invocation policy had no bindings, unlike the checkout callables.

The repair added only this binding to the existing `updateorderstatus` service in
`europe-west1`, preserving its policy metadata:

```text
member: allUsers
role: roles/run.invoker
```

This allows requests to reach the callable's Firebase authentication and ownership
checks. It does not allow unauthenticated callers to update orders. No function
redeployment was required for the live policy repair, and the runtime permission
checks remain intact. The source includes a reminder, and
[functions/README.md](functions/README.md) documents the required configuration
and targeted recovery command.

Live verification after the repair:

- A request without a Firebase token reached the callable and returned JSON
  `UNAUTHENTICATED` with **Sign in to continue**.
- Signing in as Om Ahmed returned UID `stitch_om_ahmed`.
- An authenticated, deliberately invalid `placed -> placed` request reached the
  workflow validator and returned `FAILED_PRECONDITION`. The order fields and
  update timestamp were unchanged by this probe.
- The user confirmed that accepting and advancing the order worked after hot
  reload. During the latest read, the existing test order was already delivered.

The frontend now distinguishes `unauthenticated` from `permission-denied`.
Authentication failures prompt sign-in; permission failures explain that the
account must be the verified kitchen owning that order. Both messages have
English and Arabic translations. The old verification-only banner is no longer
used for every failed action.

If HTTP 401 recurs, inspect whether it is a Cloud Run rejection or the callable's
JSON authentication response before changing kitchen data. The recovery command
in the backend README repairs this one service's invocation binding.

## Mock checkout and order fixes

Mock mode previously mixed Firebase fixture IDs with local cooks/dishes, and its
checkout dependencies did not provide a complete local flow. Existing order
storage could also prevent the expected sample orders from appearing.

`MockCommerce` now supplies shared local order, vendor, dish, promo, and checkout
dependencies. `MockCheckoutRepository` supports cash and simulated card checkout,
validates the local kitchen/menu/promo, recalculates canonical prices, saves the
receipt and order, and makes that same order visible to tracking and the cook
queue. Simulated card checkout does not contact Paymob or store PAN/CVV values.

Additional changes:

- Mock **Load test cart** uses `cook_verified`, `dish_1`, and two `dish_3` items,
  totaling 180 EGP before delivery/promo adjustments.
- Saved mock carts containing the old Firebase vendor are repaired. Valid or
  deliberately empty mock carts are preserved.
- Initialization adds missing sample orders even when the order box already
  contains other data, preserving existing status edits and custom orders.
- **Reload sample orders** on Home and the cook dashboard/queue resets only
  `order_1`, `order_2`, and `order_3`, preserving customer-created orders.
- The mock verified kitchen uses a 23:59 cutoff and high capacity so the original
  17:00 seed cutoff does not block demonstrations.
- Checkout, card, and receipt screens show a **Demo checkout** notice in mock mode.
- Mock cart/order storage uses `tabkha_mock_carts` and `tabkha_mock_orders`;
  Firebase mode uses separate `tabkha_carts` and `tabkha_orders` boxes.

The three sample orders are a placed pickup for Sara, a delivery in preparation
for Omar, and a completed order. Mock users/kitchens reset on a full restart;
cart/order Hive data persists. Separate devices have separate mock data.

## Testing on devices

### Firebase across two emulators

Use this mode to watch a customer's open screen update while acting as the cook
on another emulator. From the repository, list available device IDs:

```powershell
flutter devices
```

The session used `emulator-5554` and `emulator-5556`. In separate terminals:

```powershell
flutter run -d emulator-5554
```

```powershell
flutter run -d emulator-5556
```

If needed, start a second instance of the existing AVD in another terminal:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Pixel_10 -read-only -port 5556
```

1. On the first emulator, sign in with a registered Firebase customer account.
2. Use **Load test cart** and place a fresh cash order for the simplest test, then
   open **Track order**. Older completed orders cannot be accepted again.
3. On the second emulator, sign in as `om.ahmed@tabkha.test` with its generated
   password. Open the cook queue and accept the new order.
4. Keep customer tracking open while advancing preparation, ready, the correct
   pickup/delivery handoff, and delivered. Check that the timeline updates.
5. To test cancellation, create a separate fresh order and cancel before the cook
   accepts it. Acceptance and cancellation must not both succeed.

Both app instances must use Firebase mode and the matching customer/cook
identities. Plain `flutter run` selects Firebase; do not include `MOCK=true`.

### Mock on one emulator

```powershell
flutter run -d emulator-5554 --dart-define=MOCK=true
```

All seeded mock accounts use `password123`:

| Role | Email | UID |
| --- | --- | --- |
| Customer Sara | `sara@tabkha.test` | `cust_1` |
| Customer Omar | `omar@tabkha.test` | `cust_2` |
| Verified cook | `cook@tabkha.test` | `cook_verified` |

Pending, rejected, suspended, and admin accounts are listed in the root README.
The Firebase cook email is separate from these local mock accounts.

Check out as Sara, log out, sign in as the mock cook, and advance the order. Log
out and sign back in as Sara to see the new status. Use **Reload sample orders**
for repeatable fixtures. Two mock emulators do not share orders.

`MOCK` is a compile-time flag. Stop and relaunch when switching modes; hot reload
does not change it.

## Code map

| Responsibility | Files |
| --- | --- |
| Dependency wiring and verified cook session | `lib/main.dart` |
| Shared order interface and local store | `lib/core/orders/order_repository.dart`, `lib/core/orders/local_order_repository.dart` |
| Live reads and callable adapter | `lib/services/firestore/firebase_order_repository.dart` |
| Cook controller | `lib/features/orders/cook_orders_controller.dart` |
| Cook screens | `lib/features/orders/screens/cook_dashboard_screen.dart`, `incoming_orders_screen.dart`, `cook_order_details_screen.dart` |
| Cook widgets and action messages | `lib/features/orders/widgets/cook_order_widgets.dart` |
| Customer subscription and cancellation | `lib/features/orders/order_tracking_controller.dart` |
| Customer tracking screen | `lib/features/orders/screens/order_tracking_screen.dart` |
| Home active-order cards and tracking UI | `lib/features/orders/widgets/active_order_tracking.dart`, `order_tracking_widgets.dart` |
| Mock commerce and checkout | `lib/services/mock/mock_commerce.dart`, `mock_checkout_repository.dart` |
| Mock sample reset control | `lib/features/orders/widgets/mock_order_tools.dart` |
| Tracking route and guards | `lib/core/router/app_router.dart`, `route_guard.dart` |
| Translations | `lib/core/l10n/app_en.arb`, `app_ar.arb`, generated localization files |
| Authoritative status function | `functions/src/index.ts`, `functions/src/orders/service.ts` |
| Order security rules and rules tests | `firestore.rules`, `rules_tests/orders.test.mjs` |

The `checkout` Functions codebase lives in `functions/`; the separate `accounts`
codebase lives in `functions/accounts/`. Preserve both registrations in
`firebase.json`. Existing Paymob checkout remains server-priced, and a verified
callback creates the paid order. Card details go directly to Paymob.

## Validation

The latest implementation validation on 6 December 2026 passed:

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues |
| `flutter test --reporter expanded` | 423 tests passed |
| `npm test` in `functions/` | 23 tests passed, including TypeScript build |
| Git whitespace check with `cr-at-eol` | Passed |
| Live callable probes | Authentication/ownership reached; invalid transition rejected without a write |
| User device test | Cook acceptance and subsequent updates confirmed working |

Relevant test files cover cook workflows and action errors, tracking ownership
and disposal, cancellation races, terminal states, local checkout and receipts,
cart repair, sample resets, and Arabic/large-text layout. Backend tests cover
role/ownership/verification checks, transition pairs, stale actions, idempotency,
and competing acceptance/cancellation.

The separate Firestore emulator suite has order rules and transaction/listener
coverage. Run it with `npm run test:orders` from `rules_tests/` when changing the
rules or backend integration; it was not part of the latest 423/23 test run.
Automated tests do not complete a real Paymob sandbox transaction.

The working tree uses existing Windows line endings. For a whitespace check:

```powershell
git -c core.whitespace=cr-at-eol diff --check
```

This handoff is a documentation-only addition after the implementation checks.

## Remaining work and continuation notes

- Complete a Paymob sandbox transaction on a device to verify card entry, any
  bank authentication, webhook processing, receipt, and cart clearing together.
- Push notifications for order events remain separate IS-11/12 work. Decide on
  events, recipients, delivery behavior, and background handling before treating
  existing token registration as a complete notification feature.
- Order history, review/rating actions, refunds, rejection reasons, financial
  ledgers, and missing order/contact data need their corresponding stories and
  backend contracts. Check the backlog for exact scope and priority.
- Customer cancellation currently changes order status only. It does not refund
  card payments, release capacity, reverse promo usage, or send notifications.
- An existing auth edge case can retain the previous profile when code calls
  `AuthController.login` directly over another signed-in session: the vendor
  listener uses `_session.user ?? user`. Normal testing logs out before login.
  This was not changed and did not cause the Cloud Run HTTP 401.
- Android Firebase options are configured; iOS still needs its configuration.
- Recheck branch and remote state before publishing. Do not assume the local
  `origin/main` reference is current, and do not recreate implemented stories.

For another coding session, start with this file, the root README, and
`functions/README.md`. Preserve Firebase as the production source of truth,
expected-status transactions, shared mock storage, and the existing cook UID.

## Android notifications continuation

Updated 6 December 2026, Africa/Cairo.

Implemented the agreed Android-only scope for IS-6, IS-11 and IS-12. The earnings
screen remains IS-9; no iOS configuration was added. The local `main` branch
already contains the previous two feature commits. This continuation's changes
are uncommitted; preserve unrelated work and this original handoff snapshot.

- New `onOrderCreate` and `onOrderStatusChange` triggers in the checkout codebase
  send cook/customer FCM pushes from authoritative order events. Existing token
  storage and the separate accounts/verification sender remain compatible.
- `orderNotificationEvents` uses transactional leases and per-device completion
  hashes to limit duplicate sends. Transient failures retry; dead tokens are
  pruned transactionally. A send acknowledged by FCM followed by a process crash
  can still be delivered twice. No exactly-once push guarantee is claimed.
- Delivery creates one immutable `ledger/{orderId}` transactionally, regardless
  of push success. Gross is order subtotal, commission is the stored commission,
  and net is their difference, calculated in cents. Fees/promo subsidies do not
  change the cook ledger. Its timestamp is the recorded delivery time. Old
  delivered orders are not backfilled.
- Android shows an eight-second dismissible in-app banner while open. Background
  and normally terminated apps use the OS notification. Taps resolve current
  session/ownership and open order details/tracking with a Home back destination.
  Cold-start taps survive sign-in; wrong-account taps are discarded. Legacy
  `vendor_status` taps open the cook's actual current verification state.
- Push registration now handles permission denial, rotation, pre-signout cleanup,
  account replacement, and late asynchronous results. The previously documented
  direct customer-to-cook login profile bug was corrected for this integration.
- Firestore rules allow only the owning cook/admin to read ledger entries and
  deny all client ledger writes and notification-event access. Mock mode sends
  no real FCM messages.

Validation for this continuation:

| Check | Result |
| --- | --- |
| Full Flutter test suite | 449 passed |
| `flutter analyze` | No issues |
| Functions `npm test` | 36 passed, including TypeScript compilation |
| Firestore emulator `npm run test:orders` | 10 passed, including real concurrent ledger transactions and access rules |
| Android debug APK | Built successfully |
| Git whitespace check with `cr-at-eol` | Passed |
| Live order-push/device acceptance | Pending deployment and two-device testing |

The targeted deployment script is `npm run deploy:notifications` from
`functions/`. It deploys only the two new order triggers and Firestore rules;
it leaves checkout/Paymob/status callables and the accounts codebase untouched.
See `functions/README.md` for payload, retry/ledger contracts, monitoring,
deployment and rollback commands. No Firebase deployment or live FCM send was
performed during this implementation. No Android device was connected during
the automated verification; use fresh orders after deploying the triggers.
