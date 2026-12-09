import '../../core/l10n/app_localizations.dart';
import '../../core/models/models.dart';
import '../../core/reviews/review_repository.dart';

/// "What did you like most?" chips, stored as these keys in
/// `reviews.highlights` (summarizeReviews reads them by key).
const kReviewHighlights = [
  'tasty',
  'on_time',
  'good_portion',
  'fresh',
  'well_packed',
];

const kReviewCommentMax = 300;

String highlightLabel(AppLocalizations l, String key) => switch (key) {
  'tasty' => l.rateChipTasty,
  'on_time' => l.rateChipOnTime,
  'good_portion' => l.rateChipGoodPortion,
  'fresh' => l.rateChipFresh,
  'well_packed' => l.rateChipWellPacked,
  _ => key,
};

String starWord(AppLocalizations l, int rating) => switch (rating) {
  1 => l.rateLabel1,
  2 => l.rateLabel2,
  3 => l.rateLabel3,
  4 => l.rateLabel4,
  _ => l.rateLabel5,
};

/// "Very good (4/5)".
String starLabel(AppLocalizations l, int rating) =>
    l.rateLabelWithScore(starWord(l, rating), rating);

/// The first word of the account name, as firestore.rules check it
/// (`name.trim().split(' ')[0]`).
String reviewerFirstName(String name) => name.trim().split(' ').first;

/// The review of [order], if any. Reviews are stored under the order id
/// (AL-8); older seed reviews have their own id, so this also checks by
/// `orderId`.
Future<Review?> findOrderReview(ReviewRepository repo, Order order) async {
  final direct = await repo.get(order.id);
  if (direct != null) return direct;
  if (!await repo.existsForOrder(order.id)) return null;
  final mine = await repo.listForVendor(order.vendorId);
  return mine.where((r) => r.orderId == order.id).firstOrNull;
}
