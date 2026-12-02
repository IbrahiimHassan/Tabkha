# Tabkha

Flutter + Firebase mobile app.

## Develop with the sample accounts

From this directory, run:

```powershell
flutter run --dart-define=MOCK=true
```

All sample accounts use the password `password123`:

| Role | Email |
| --- | --- |
| Customer | `sara@tabkha.test` |
| Second customer | `omar@tabkha.test` |
| Verified cook | `cook@tabkha.test` |
| Pending cook | `pending@tabkha.test` |
| Rejected cook | `rejected@tabkha.test` |
| Suspended cook | `suspended@tabkha.test` |
| Admin | `admin@tabkha.test` |

These accounts exist only in the mock backend; they are not seeded into Firebase
Authentication. Live accounts need to be registered separately. To promote a live
account to admin, set both `role: "admin"` and `isAdmin: true` on its
`users/<Firebase Auth UID>` document using the Firebase console.

Sign in as Sara and tap **Your Cart** on Home to preview the Stitch cart. The first
mock cart contains sample dishes; edits are saved locally with Hive, separately
for each customer. Removing every item keeps the cart empty after a restart.
Mock and live carts use separate storage boxes. Sample promo validation is a local
preview; live checkout must validate prices and redeem promos on the server.
From the cart, Continue to checkout opens the Stitch checkout: pickup or delivery,
an editable address, requested time, cash or card, promo codes, and calculated
totals. Pickup is free; the preview delivery fee is 15 EGP.

In mock mode, cash checkout and the card preview both save an order to the local
`tabkha_mock_orders` Hive box before clearing the cart. Order details remain
available through `OrderRepository` for the future history and tracking screens.
Checkout details are saved alongside the existing Order map, without changing
the shared Order model.

The card screen is explicitly a local UI preview. It offers approval and decline
previews and does not call Paymob or collect card details. Paymob sandbox will be
connected through deployed Firebase Functions in the next backend step; no
Firebase emulator is configured. Checkout submission is disabled in live mode
until that backend exists. Preview orders are not sent to cooks or Firebase.

## Next steps
- Android Firebase options are configured; configure iOS before running on iOS.
- TODO (Blaze): wire `lib/services/fcm/notify.dart` to Cloud Functions.
- Gemini / Cloud Functions / Cloud Storage deliberately deferred.

## Checkout Functions

The TypeScript backend is registered under the `checkout` codebase in
`firebase.json` and linked to project `tabkha-9f4cd`. See
[functions/README.md](functions/README.md) for endpoint contracts, deployment,
Paymob test credentials, region settings, and current integration limits.
The Paymob endpoints deploy disabled until their test configuration and Secret
Manager credentials are supplied. The Flutter checkout remains a local preview
until its Firebase adapter is connected.
