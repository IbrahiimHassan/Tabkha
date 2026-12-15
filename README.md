<div align="center">

<img src="docs/img/logo.png" alt="Tabkha logo" width="120" />

# Tabkha &nbsp; طبخة

### List a dish in 30 seconds. Eat like someone's home.

A mobile marketplace that connects **verified home cooks** in Egypt with customers who want real home-made food.
A cook photographs her dish and says a few words in Egyptian Arabic. **Snap &amp; Speak** turns that into a complete bilingual listing.

[![Flutter](https://img.shields.io/badge/Flutter-Android%20%7C%20iOS-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%C2%B7%20Firestore%20%C2%B7%20FCM-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Gemini](https://img.shields.io/badge/AI-Google%20Gemini-4285F4?logo=googlegemini&logoColor=white)](https://ai.google.dev)
[![Languages](https://img.shields.io/badge/Languages-English%20%C2%B7%20%D8%A7%D9%84%D8%B9%D8%B1%D8%A8%D9%8A%D8%A9-004F37)](#-features)
[![Course](https://img.shields.io/badge/GUC-CSEN%201114-A6470C)](#-the-team)

[**Proposal (PDF)**](docs/Tabkha_Milestone1_Proposal.pdf) &nbsp;|&nbsp; [**Pitch deck**](docs/Tabkha_Pitch.pptx) &nbsp;|&nbsp; [**Developer guide**](docs/DEVELOPMENT.md) &nbsp;|&nbsp; [**Cloud Functions**](functions/README.md)

</div>

---

## Contents

- [Why Tabkha](#-why-tabkha)
- [The trust layer](#-the-trust-layer)
- [Features](#-features)
- [The order journey](#-the-order-journey)
- [Snap &amp; Speak, the AI feature](#-snap--speak-the-ai-feature)
- [Screens and wireframes](#-screens-and-wireframes)
- [Architecture](#-architecture)
- [Database](#-database)
- [Security](#-security)
- [Cloud Functions](#-cloud-functions)
- [Business model](#-business-model)
- [Getting started](#-getting-started)
- [Project structure](#-project-structure)
- [The team](#-the-team)

---

## 🍲 Why Tabkha

Many women in Egypt cook very well but cannot work outside the home. Some already sell through WhatsApp and Facebook groups, and that informal selling has three gaps:

| | The gap | What it looks like today | How Tabkha answers |
|---|---|---|---|
| 🔒 | **No trust** | A buyer cannot tell whether the kitchen is clean or the seller is who she says she is | Admin verification of ID, kitchen photos and a hygiene pledge. No cook is visible until approved |
| ✍️ | **Listing effort** | A post is a blurry photo and a phone number, because writing ingredients, allergens and a price is hard | **Snap &amp; Speak**: a photo and a voice note become a full listing in Arabic and English |
| 📋 | **No order management** | Orders are chat messages that get lost. Nobody knows if the food is ready | A live order workflow with push notifications for both sides |

Customers who want affordable, healthier, authentic food mostly choose between restaurants and fast-food apps. Home cooking exists nearby, but it is hard to find and harder to trust. Tabkha makes it easy to find and safe to order.

## 🛡️ The trust layer

No cook appears anywhere in the app until an admin has checked her identity and kitchen. A cook submits her kitchen name, address and location, phone, a **private** ID photo, kitchen photos and a signed hygiene and allergen pledge, then waits in an admin queue.

| State | Visible to customers | What the cook sees |
|---|---|---|
| `pending` | No | An "Under review" screen. She can only save draft dishes |
| `verified` | **Yes** | Her full dashboard. She can publish dishes and receive orders |
| `rejected` | No | The admin's written reason. She can edit and resubmit |
| `suspended` | No | A read-only suspended screen, used after complaints or very low ratings |

This gate is enforced in **Firestore security rules**, not only in the interface. A customer can read a vendor or a dish only if the vendor is verified. See [Security](#-security).

## ✨ Features

<table>
<tr>
<td width="33%" valign="top">

### 🧑‍🍳 Cook
- Three-step onboarding, with the kitchen pinned on a **map**
- **Snap &amp; Speak** listing by photo and voice
- Daily capacity and order cutoff time
- Live incoming-orders screen with status controls
- Earnings ledger and dashboard
- Weekly AI insight and a simulated Premium plan
- Kitchen state screens: under review, rejected, suspended

</td>
<td width="33%" valign="top">

### 🍽️ Customer
- Feed of **verified cooks near you**, plus a live nearby map
- "For You" recommendations with a reason per dish
- Search with diet, allergen, price, rating and distance filters
- Cook profile with an AI review summary
- Cart (one cook at a time), promo codes, cash or card (Paymob sandbox)
- Live order tracking and push notifications
- Call or WhatsApp the cook once she accepts
- Order history, rating and review

</td>
<td width="33%" valign="top">

### 🛡️ Admin
- Application queue with the private ID shown on request
- Approve, or reject with a written reason
- Suspend and reinstate cooks
- Promo code management
- Own Profile tab

### 🌍 Platform
- English and **Arabic with right-to-left layout**
- Large-text accessibility mode
- Light and dark theme
- Branded password reset email and page
- Offline banner and cached menus

</td>
</tr>
</table>

## 🧭 The order journey

One workflow between a customer and a cook, saved in Firestore and visible to both in real time. Clients never write a status directly. Both apps call one Cloud Function, `updateOrderStatus`, which checks the caller's role and validates the transition inside a Firestore transaction.

<p align="center">
  <img src="docs/img/order-state-machine.png" alt="Order state machine: placed, accepted, preparing, ready, out for delivery or picked up, delivered, rated, plus rejected and cancelled" width="100%" />
  <br/><sub><b>Order state machine.</b> Each arrow is labelled with the role allowed to make the transition. The customer can cancel only from <code>placed</code>.</sub>
</p>

1. The customer places an order. A document is created with status `placed`.
2. A trigger pushes it to the cook, whose incoming-orders screen updates live.
3. The cook accepts or rejects, then moves it through `preparing`, `ready`, `out_for_delivery` or `picked_up`, and `delivered`.
4. Each change pushes a notification to the customer, and tapping it opens that exact order.
5. After delivery the customer can rate the order once.

Capacity is protected too: when two customers order the last portions at once, one Firestore transaction checks the kitchen's daily limit, reserves the portions and creates the order, so the second customer sees a full kitchen.

## 🎙️ Snap &amp; Speak, the AI feature

The hardest step for a cook is not handling an order. It is getting a dish listed at all. Snap &amp; Speak replaces a ten-field bilingual form with a photo and a voice note.

<p align="center">
  <img src="docs/img/snap-and-speak-flow.png" alt="Snap and Speak flow: photo and voice note on the phone, generateListing Cloud Function with Gemini, editable draft, publish" width="100%" />
  <br/><sub><b>Snap &amp; Speak flow.</b> Capture on the phone, <code>generateListing</code> calls Gemini and validates the JSON, then the cook reviews and publishes.</sub>
</p>

- The photo is labelled **on the device** with ML Kit, and the cook records a short voice note, for example *"محشي كوسة بالرز والشبت، والطبق بخمسة وتسعين جنيه"*.
- `generateListing` sends the photo and audio to **Gemini** in one call and adds the average price of similar dishes. It returns a validated JSON listing: title and description in Arabic and English, tags, likely allergens, and a suggested price range with a reason.
- The cook edits anything, **must confirm the allergens**, and publishes. A typed-text fallback is always on the same screen.
- The Gemini key never ships in the app: every call goes through a Cloud Function, and each user has a daily call cap.

Two more AI features run on the customer side. `getRecommendations` ranks nearby dishes with Gemini from a small taste profile and caches the result per user. `summarizeReviews` writes a short "highlights and good to know" summary for each cook.

## 📱 Screens and wireframes

The app has about **48 screens across three roles**. The visual identity is a herb-green primary colour, a saffron accent and a warm cream background, chosen to feel like a home kitchen rather than a delivery app. These are the six wireframes that carry the core of the product, from the [Milestone 1 report](docs/Tabkha_Milestone1_Proposal.pdf).

<table align="center">
<tr>
<td align="center" width="33%"><img src="docs/img/wireframes/01-customer-home.png" alt="Customer home" width="230" /><br/><sub><b>Customer Home</b><br/>Nearby verified cooks and the "For You" row</sub></td>
<td align="center" width="33%"><img src="docs/img/wireframes/02-cook-profile.png" alt="Cook profile" width="210" /><br/><sub><b>Cook profile</b><br/>Verified badge, capacity, AI review summary</sub></td>
<td align="center" width="33%"><img src="docs/img/wireframes/03-order-tracking.png" alt="Order tracking" width="160" /><br/><sub><b>Order tracking</b><br/>Live status stepper</sub></td>
</tr>
<tr>
<td align="center"><img src="docs/img/wireframes/04-cook-incoming-orders.png" alt="Cook incoming orders" width="250" /><br/><sub><b>Cook incoming orders</b><br/>Accept, reject and status buttons</sub></td>
<td align="center"><img src="docs/img/wireframes/05-snap-and-speak-review.png" alt="Snap and Speak review and publish" width="240" /><br/><sub><b>Snap &amp; Speak review</b><br/>Editable AI draft, required allergens</sub></td>
<td align="center"><img src="docs/img/wireframes/06-admin-application-review.png" alt="Admin application review" width="225" /><br/><sub><b>Admin application review</b><br/>Private ID, approve or reject with a reason</sub></td>
</tr>
</table>

### Navigation and protected routes

`go_router` redirects decide where a user lands. Without a session only login, register and forgot password are reachable. Customers cannot open cook or admin routes, and a cook's route depends on her verification state. Notification deep links work from the foreground, background and terminated states.

<p align="center">
  <img src="docs/img/navigation-and-routes.png" alt="Navigation: splash, session check, role, cook status, and the customer, cook and admin shells" width="100%" />
  <br/><sub><b>Navigation and protected routes.</b> Redirects depend on the session, the role and, for cooks, the verification state.</sub>
</p>

## 🏗️ Architecture

The system has three parts: the **Flutter app**, **Firebase**, and **Cloud Functions** that hold all server logic and every external API key. The app talks to Firebase directly for sign-in, live streams and uploads, and calls callable Functions for anything that must be validated on the server.

<p align="center">
  <img src="docs/img/architecture.png" alt="System architecture: Flutter app, Cloud Functions in TypeScript, and Firebase services" width="100%" />
  <br/><sub><b>System architecture.</b> The Gemini key stays in Functions secrets.</sub>
</p>

| Layer | Choice | Why |
|---|---|---|
| App | Flutter, Android and iOS | One codebase for both platforms |
| State | `provider` and `StreamProvider` | Streams map directly onto Firestore snapshots |
| Navigation | `go_router` with redirects | Protected routes by auth, role and verification state, plus deep links |
| Backend | Firebase Auth, Cloud Firestore, Storage, FCM | Real-time data, rules-based security and push in one platform |
| Server logic | Cloud Functions (Node.js 22) | Order transitions, payments, notifications and every Gemini call, with no keys in the app |
| AI | Gemini API, ML Kit image labelling | Image, audio and text in one call, and free on-device labels |
| Location | `geolocator`, `geoflutterfire_plus`, `flutter_map`, OpenStreetMap | Nearby search with geohash queries and the cook map |
| Local storage | Hive and SharedPreferences | Cart, cached menus, drafts and settings |
| Payments | Paymob (sandbox) | Card payments confirmed by a verified server callback |

The code is organised **by feature**, so screens never call Firebase directly: they go through repository interfaces that have a mock with seed data.

## 🗄️ Database

Cloud Firestore holds **13 core collections**. The rule behind the design is that **every collection has exactly one owner, and only that owner's code writes it**. Everyone else reads it, so nobody overwrites anyone else's data.

<p align="center">
  <img src="docs/img/firestore-schema.png" alt="Firestore schema with users, vendors, dishes, vendorStats, insights, subscriptions, orders, reviews, ledger, promoCodes, preferences, recommendations and fcmTokens" width="85%" />
  <br/><sub><b>Firestore schema.</b> Header colours show the owner of each collection: green Ibrahim, saffron Aly, blue Islam.</sub>
</p>

| Collection | Owner | Key fields | Read by |
|---|---|---|---|
| `users` | Ibrahim | uid, role, name, phone, photoUrl, language, isAdmin | The user, admins |
| `vendors` | Ibrahim | kitchenName, address, geo, verificationStatus, isVerified, dailyCapacity, cutoffTime | Customers (verified only), the cook, admins |
| `dishes` | Ibrahim | vendorId, vendorVerified, titleAr/En, price, tags, allergens, isAvailable | Customers (verified only), the cook |
| `vendorStats` | Aly | ratingAvg, ratingCount, reviewSummary | Everyone signed in |
| `reviews` | Aly | orderId, vendorId, rating, comment | Everyone signed in |
| `preferences`, `recommendations` | Aly | diet, avoidAllergens, budget, ranking | The user |
| `orders` | Islam | items (snapshot), subtotal, commission, total, deliveryType, status, statusHistory | The customer and cook of that order, admins |
| `ledger` | Islam | orderId, vendorId, gross, commission, net | The cook, admins |
| `promoCodes`, `subscriptions`, `insights`, `fcmTokens` | Islam | code, percent, plan, weekOf, devices | Functions and admins |

Two design choices are worth knowing. A cook's rating and AI summary live in `vendorStats`, so Aly's functions never write to Ibrahim's `vendors`. And order items are a **snapshot** of name, price and quantity, so editing a dish later never changes order history or the ledger.

## 🔐 Security

Security rules carry the trust layer. The role is immutable after registration, and no client can write `isAdmin`. Protected fields (`isVerified`, `verificationStatus`, `plan`, `commission`, `total`) can be written only by Cloud Functions or an admin. Order status changes only through `updateOrderStatus`, and a review is allowed once, on a delivered order. In Storage, dish photos are public to read and owner-write only, and **ID documents are readable only by their owner and admins**.

<details>
<summary>The verification gate on dishes (Firestore rules)</summary>

```
match /dishes/{dishId} {
  allow read: if resource.data.vendorVerified == true
             || isOwner(resource.data.vendorId) || isAdmin();
  allow create: if isOwner(request.resource.data.vendorId)
             && request.resource.data.vendorVerified == false;
  allow update: if isOwner(resource.data.vendorId)
             && !request.resource.data.diff(resource.data)
                  .affectedKeys().hasAny(['vendorId', 'vendorVerified']);
}
```

</details>

Secrets (the Gemini key, Paymob keys and the mail password) live in **Firebase Functions secrets**, never in the repository or this README. Private cook phone numbers are exposed only through a Function that answers the customer of an accepted order.

## ☁️ Cloud Functions

All server logic is in four Firebase codebases, deployed to `europe-west1`. See [`functions/README.md`](functions/README.md) for contracts and deployment.

<details>
<summary>Show every function</summary>

| Codebase | Folder | Functions |
|---|---|---|
| `checkout` (TypeScript) | `functions/` | `quoteCheckout`, `placeCashOrder`, `getCheckoutStatus`, `createPaymobIntention`, `paymobWebhook`, `updateOrderStatus`, `onOrderCreate`, `onOrderStatusChange`, `autoCancelUnansweredOrders`, `weeklyCookInsights`, `continueWeeklyCookInsights`, `requestWeeklyInsight`, `setSimulatedPlan` |
| `accounts` | `functions/accounts` | `generateListing`, `publishDish`, `onVendorStatusChange`, `resubmitApplication`, `checkPromoCode`, `getOrderContact` |
| `discovery` | `functions/discovery` | `getRecommendations`, `summarizeReviews` |
| `mailer` | `functions/mailer` | `sendPasswordResetEmail` |

</details>

## 💰 Business model

Tabkha earns a **commission of 8 to 12 percent** on every order, calculated by a Cloud Function and recorded in a ledger on delivery. The app uses 10 percent: on a 150 EGP order Tabkha earns 15 EGP and the cook keeps 135 EGP. A second stream is a monthly **Vendor Premium** plan with featured placement and the weekly AI insight (a simulated toggle in this project). Promo codes for first orders are treated as an acquisition cost.

The report's unit-economics check (all inputs are assumptions) puts the contribution at about 13 EGP per order after Firebase, Gemini and promo costs, and break-even at about 385 orders a month. Launch is neighbourhood by neighbourhood, starting with one district, because a food marketplace only works when cooks and customers are close.

## 🚀 Getting started

**Prerequisites:** Flutter (Dart `^3.13.2`), Android Studio or a device, Node.js 22 and the Firebase CLI for the backend.

```bash
git clone https://github.com/IbrahiimHassan/Tabkha.git
cd Tabkha
flutter pub get
```

**Run against the live Firebase project** (sign in with a registered account):

```bash
flutter run
```

**Run with no backend**, using seeded in-memory users and kitchens:

```bash
flutter run --dart-define=MOCK=true
```

In mock mode, sign in as `sara@tabkha.test` (customer), `cook@tabkha.test` (verified cook) or `admin@tabkha.test` (admin), all with the password `password123`. The full list of mock accounts, checkout testing, notifications and seeding is in the **[developer guide](docs/DEVELOPMENT.md)**.

**Run the tests**

```bash
flutter test                              # app: widget, controller and repository tests
cd functions && npm test                  # checkout functions
cd functions/accounts && npm test         # accounts functions (Firestore emulator)
cd functions/discovery && npm test        # recommendations and review summaries
cd rules_tests && npm test                # Firestore and Storage security rules (emulator)
```

**Deploy a backend codebase**

```bash
firebase deploy --only functions:accounts --project <your-project-id>
```

## 🗂️ Project structure

```
Tabkha/
├── lib/
│   ├── core/            theme, router, l10n (en, ar), shared models and widgets
│   ├── features/        auth, profile, vendor_onboarding, snap_speak, discovery, cart,
│   │                    checkout, orders, reviews, dashboard, earnings, premium, admin
│   └── services/        firestore, functions, storage, fcm, location, hive, payments, mock
├── functions/           checkout (TypeScript), accounts, discovery, mailer (Cloud Functions)
├── hosting/             branded password-reset page and app icon (Firebase Hosting)
├── rules_tests/         Firestore and Storage security-rules tests
├── test/                Flutter tests
├── firestore.rules  storage.rules  firestore.indexes.json  firebase.json
└── docs/                proposal, pitch deck, developer guide and figures
```

## 👥 The team

Built for **CSEN 1114, Mobile Application Development**, at the German University in Cairo (Winter 2026), under the supervision of Assoc. Prof. Milad Ghantous. The work is split by domain, not by layer, so each of us built complete features from screen to rules.

<p align="center">
  <img src="docs/img/team-ownership.png" alt="Team ownership and dependencies across the three members' domains" width="100%" />
  <br/><sub><b>Team ownership.</b> Dotted arrows are read-only access through repository interfaces. The dashed red arrow is the single cross-owner write.</sub>
</p>

| Member | Domain | Collections owned | Highlights |
|---|---|---|---|
| **Ibrahim Hassan** | Accounts, cook onboarding and dishes | `users`, `vendors`, `dishes` | Auth and roles, route guards, onboarding and verification, **Snap &amp; Speak**, security rules, password reset |
| **Aly Talaat** | Discovery, reviews and admin | `vendorStats`, `reviews`, `preferences`, `recommendations` | Home and search, geohash and map, "For You", review summaries, localisation, admin screens |
| **Islam Zidan** | Orders and money | `orders`, `ledger`, `promoCodes`, `subscriptions`, `insights`, `fcmTokens` | Cart and checkout, Paymob, order state machine, notifications, earnings, Premium |

---

<div align="center">

**Tabkha** · *a cooked dish, in Egyptian Arabic*

[Proposal](docs/Tabkha_Milestone1_Proposal.pdf) · [Pitch](docs/Tabkha_Pitch.pptx) · [Developer guide](docs/DEVELOPMENT.md)

</div>
