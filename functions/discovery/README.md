# Discovery Cloud Functions (codebase `discovery`, owner: Aly)

JavaScript, Node 22, region `europe-west1`. Registered in `firebase.json` as
its own codebase, so it deploys separately from `checkout` (Islam) and
`accounts` (Ibrahim).

## summarizeReviews (AL-11)

Firestore trigger on `reviews/{orderId}` create:

1. **Every review** – in one transaction, adds the rating to
   `vendorStats/{vendorId}` (`ratingSum`, `ratingCount`, `ratingAvg`).
   `vendorStats/{vendorId}/counted/{orderId}` marks the review as counted, so a
   retried event is not counted twice. Invalid ratings (not 1–5) are skipped.
2. **Every 5 reviews** (count reaches 5, 10, 15, …) – reads her latest 30
   reviews, asks Gemini for `{highlights[], goodToKnow[]}` (structured output),
   validates it and writes `reviewSummary` + `summaryAt` in the format the app
   parses:

   ```
   Highlights:
   - Generous portions with home-style spices.
   Good to know:
   - Pickup can be slow on Fridays.
   ```

   At most 5 bullets, English, only what reviews say. If Gemini fails or
   answers badly, the **old summary is kept** and an error is logged (vendor id
   only, never review text).
3. **Cost control** – at most 3 summaries per cook per UTC day
   (`summaryDay` / `summaryCallsToday` on `vendorStats`).

Extra fields on `vendorStats` (`ratingSum`, `summaryForCount`, `summaryDay`,
`summaryCallsToday`) are ignored by the app's `VendorStats.fromMap`.

The reviews query needs the `reviews (vendorId ↑, createdAt ↓)` index in
`firestore.indexes.json`.

## Gemini setup (same as `functions/accounts`)

- **With a key** (Gemini Developer API): put it in the gitignored
  `functions/discovery/.env.tabkha-9f4cd`:

  ```
  GEMINI_API_KEY=your-key
  ```

- **Without a key**: the function uses Gemini on Vertex AI with its own service
  account (enable the Vertex AI API on the project).

Optional in the same file: `GEMINI_MODEL` (default `gemini-3.1-flash-lite`),
`GEMINI_LOCATION` (Vertex region, default `global`). Never commit the key;
`functions/discovery/.gitignore` ignores `.env*`.

## Test

```
cd functions/discovery
npm ci
npm test
```

Unit tests use an in-memory fake Firestore and a fake Gemini, so no emulator or
Java is needed.

## Deploy only this codebase

From the repo root:

```
cd functions/discovery && npm ci && cd ../..
npx --yes firebase-tools@15.37.0 deploy --only functions:discovery --project tabkha-9f4cd
```

The reviews index deploys with the Firestore indexes
(`deploy --only firestore:indexes`); check the console for hand-made indexes
first, since the CLI treats `firestore.indexes.json` as the full list.
