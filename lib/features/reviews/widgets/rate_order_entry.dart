import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/reviews/review_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../review_highlights.dart';

/// AL-8 entry point on Islam's order tracking screen: "Rate this order" for a
/// delivered order, "You rated this order" once a review exists (or the order
/// is rated). Nothing for any other status.
class RateOrderEntry extends StatefulWidget {
  const RateOrderEntry({super.key, required this.order});
  final Order order;

  @override
  State<RateOrderEntry> createState() => _RateOrderEntryState();
}

class _RateOrderEntryState extends State<RateOrderEntry> {
  Future<Review?>? _review;

  bool get _relevant =>
      widget.order.status == OrderStatus.delivered ||
      widget.order.status == OrderStatus.rated;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(RateOrderEntry old) {
    super.didUpdateWidget(old);
    if (old.order.status != widget.order.status ||
        old.order.id != widget.order.id) {
      _check();
    }
  }

  void _check() {
    if (!_relevant) {
      _review = null;
      return;
    }
    ReviewRepository? repo;
    try {
      repo = context.read<ReviewRepository>();
    } on ProviderNotFoundException {
      repo = null;
    }
    _review = repo == null
        ? Future.value(null)
        : findOrderReview(
            repo,
            widget.order,
          ).then<Review?>((r) => r, onError: (Object _) => null);
  }

  Future<void> _open() async {
    await context.pushNamed(
      AppRoutes.rateOrder,
      pathParameters: {'orderId': widget.order.id},
    );
    if (mounted) setState(_check);
  }

  @override
  Widget build(BuildContext context) {
    if (!_relevant) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return FutureBuilder<Review?>(
      future: _review,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final review = snap.data;
        final rated =
            review != null || widget.order.status == OrderStatus.rated;
        if (!rated) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton.icon(
              key: const Key('rate-order-entry'),
              onPressed: _open,
              icon: const Icon(Icons.star_outline_rounded),
              label: Text(l.rateThisOrder),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            key: const Key('rate-order-done'),
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _open,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.rateYouRated,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (review != null) ...[
                      const Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: AppColors.saffron,
                      ),
                      Text(
                        '${review.rating}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      l.rateView,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
