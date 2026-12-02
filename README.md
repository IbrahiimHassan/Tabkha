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
The app always uses Firebase Authentication and the deployed checkout Functions.
The old `MOCK` flag and simulated payment controls have been removed.

The test cart references actual verified Firestore records:

| Record | ID | Price |
| --- | --- | --- |
| Cook / kitchen | `stitch_om_ahmed` | Om Ahmed |
| Stuffed zucchini | `stitch_zucchini` | 95 EGP |
| Rice pudding | `stitch_rice_pudding` | 80 EGP |

The cart contains one zucchini dish and two puddings, with no promo: 255 EGP for
pickup or 270 EGP for delivery. Choose pickup, or enter a delivery address, then
select **Card** and continue. The payment screen opens Paymob's native sandbox
checkout. Its test card is shown in the app: `5123 4567 8901 2346`, expiry `12/30`,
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

## Next steps
- Android Firebase options are configured; configure iOS before running on iOS.
- TODO (Blaze): wire `lib/services/fcm/notify.dart` to Cloud Functions.
- Gemini and Cloud Storage integration remain deferred; checkout Functions are
  configured under `functions/`.

## Checkout Functions

The TypeScript backend is registered under the `checkout` codebase in
`firebase.json` and linked to project `tabkha-9f4cd`. See
[functions/README.md](functions/README.md) for endpoint contracts, deployment,
Paymob test credentials, region settings, and current integration limits.
Paymob's test configuration and Secret Manager credentials are set in the current
project. New environments must configure those credentials before card testing.
