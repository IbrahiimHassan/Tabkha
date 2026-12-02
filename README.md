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
Checkout currently opens a placeholder while its screen is being built.

## Next steps
- Android Firebase options are configured; configure iOS before running on iOS.
- TODO (Blaze): wire `lib/services/fcm/notify.dart` to Cloud Functions.
- Gemini / Cloud Functions / Cloud Storage deliberately deferred.
