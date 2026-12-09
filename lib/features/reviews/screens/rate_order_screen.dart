import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/orders/order_repository.dart';
import '../../../core/reviews/review_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../discovery/kitchen_source.dart';
import '../../discovery/widgets/dish_widgets.dart' show kitchenInitials;
import '../../discovery/widgets/profile_widgets.dart'
    show ProfileCard, ProfileMessage;
import '../../discovery/widgets/shared_widgets.dart';
import '../order_rated_marker.dart';
import '../rate_order_controller.dart';
import '../review_highlights.dart';

const _gold = Color(0xFF8A5A00);

/// AL-8 Rate order: stars, "liked most" chips and a comment, once per
/// delivered order. Pops with `true` after a review is saved.
class RateOrderScreen extends StatefulWidget {
  const RateOrderScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<RateOrderScreen> createState() => _RateOrderScreenState();
}

class _RateOrderScreenState extends State<RateOrderScreen> {
  late final RateOrderController _rate;
  final _comment = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().session.user;
    OrderRatedMarker marker;
    try {
      marker = context.read<OrderRatedMarker>();
    } on ProviderNotFoundException {
      marker = const ServerOrderRatedMarker();
    }
    _rate = RateOrderController(
      orderId: widget.orderId,
      uid: user?.uid,
      customerName: user?.name ?? '',
      orders: context.read<OrderRepository>(),
      reviews: context.read<ReviewRepository>(),
      kitchens: context.read<KitchenSource>(),
      marker: marker,
    )..load();
    _comment.addListener(() {
      _rate.setComment(_comment.text);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _comment.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _leave() {
    final saved = _rate.status == RateStatus.thanks;
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.goNamed(AppRoutes.customerHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _rate,
      builder: (context, _) {
        final r = _rate;
        return PopScope(
          canPop: r.status != RateStatus.thanks,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave();
          },
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              toolbarHeight: 64,
              titleSpacing: 0,
              leading: BackButton(onPressed: _leave),
              title: Text(
                l.rateTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: IconButton(
                    tooltip: l.profileTooltip,
                    onPressed: () => context.pushNamed(AppRoutes.profile),
                    icon: const CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.primary,
                      child: Icon(
                        Icons.person_outline,
                        size: 21,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: switch (r.status) {
              RateStatus.loading => Semantics(
                key: const Key('rate-loading'),
                label: l.rateLoading,
                liveRegion: true,
                child: const Center(child: CircularProgressIndicator()),
              ),
              RateStatus.error => _centered(
                ProfileMessage(
                  key: const Key('rate-error'),
                  error: true,
                  icon: Icons.warning_amber_rounded,
                  title: l.homeErrorTitle,
                  body: l.rateLoadError,
                  action: OutlinedButton(
                    key: const Key('rate-retry'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 48),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: r.load,
                    child: Text(l.homeRetry),
                  ),
                ),
              ),
              RateStatus.notYours => _centered(
                ProfileMessage(
                  key: const Key('rate-not-yours'),
                  icon: Icons.lock_outline,
                  title: l.rateNotYoursTitle,
                  body: l.rateNotYoursBody,
                ),
              ),
              RateStatus.notDelivered => _centered(
                ProfileMessage(
                  key: const Key('rate-not-delivered'),
                  icon: Icons.schedule,
                  title: l.rateNotDeliveredTitle,
                  body: l.rateNotDeliveredBody,
                ),
              ),
              RateStatus.thanks => _centered(_Thanks(onDone: _leave)),
              RateStatus.reviewed || RateStatus.form => _content(context, r),
            },
          ),
        );
      },
    );
  }

  Widget _centered(Widget child) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    ),
  );

  Widget _content(BuildContext context, RateOrderController r) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cookName = r.kitchen?.kitchenName ?? '';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          key: const Key('rate-list'),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
          children: [
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _OrderHeader(order: r.order!, kitchen: r.kitchen),
                  const SizedBox(height: 20),
                  if (r.status == RateStatus.reviewed)
                    _Reviewed(review: r.review)
                  else ...[
                    Text(
                      l.rateQuestion,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _StarPicker(value: r.rating, onChanged: r.setRating),
                    const SizedBox(height: 4),
                    Text(
                      r.rating == null
                          ? l.rateTapToRate
                          : starLabel(l, r.rating!),
                      key: const Key('rate-star-label'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: r.rating == null
                            ? AppColors.onSurfaceVariant
                            : _gold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l.rateLikedMost,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in kReviewHighlights)
                          FilterChip(
                            key: ValueKey('rate-chip-$k'),
                            label: Text(highlightLabel(l, k)),
                            selected: r.highlights.contains(k),
                            selectedColor: AppColors.primary,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: r.highlights.contains(k)
                                  ? Colors.white
                                  : AppColors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) => r.toggleHighlight(k),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l.rateCommentLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('rate-comment'),
                      controller: _comment,
                      enabled: !r.submitting,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: kReviewCommentMax,
                      decoration: InputDecoration(
                        hintText: l.rateCommentHint,
                        fillColor: AppColors.surfaceLow,
                        helperText: l.ratePublic,
                        helperStyle: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (cookName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        l.rateHelps(cookName),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (r.submitFailed) ...[
                      const SizedBox(height: 12),
                      Text(
                        l.rateSubmitFailed,
                        key: const Key('rate-submit-failed'),
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('rate-submit'),
                      onPressed: r.canSubmit
                          ? () {
                              FocusScope.of(context).unfocus();
                              r.submit();
                            }
                          : null,
                      child: r.submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    l.rateSubmit,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.send_outlined, size: 20),
                              ],
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderHeader extends StatelessWidget {
  const _OrderHeader({required this.order, required this.kitchen});
  final Order order;
  final Vendor? kitchen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.onSurfaceVariant,
    );
    final number = order.id.length > 6
        ? order.id.substring(order.id.length - 6)
        : order.id;
    final names = order.items
        .map((i) => i.name)
        .where((n) => n.isNotEmpty)
        .join(', ');
    final count = order.items.fold<int>(0, (s, i) => s + i.quantity);
    final deliveredAt = order.statusHistory
        .where((e) => e.status == OrderStatus.delivered)
        .lastOrNull
        ?.at;
    final photo = kitchen?.kitchenPhotoUrls.isEmpty ?? true
        ? null
        : kitchen!.kitchenPhotoUrls.first;
    return Container(
      key: const Key('rate-order-header'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: ClipOval(
              child: photo == null
                  ? CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        kitchenInitials(kitchen?.kitchenName ?? '?'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : PhotoThumb(url: photo, width: 56, height: 56),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kitchen != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        kitchen!.kitchenName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      InfoPill(
                        text: l.homeVerified,
                        icon: Icons.verified_outlined,
                      ),
                    ],
                  ),
                const SizedBox(height: 2),
                Text(
                  '${l.rateOrderNumber(number.toUpperCase())} • ${l.rateItems(count, names)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
                if (deliveredAt != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        size: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          l.rateDeliveredAt(
                            DateFormat.yMMMd(l.localeName)
                                .add_jm()
                                .format(deliveredAt),
                          ),
                          style: muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StarPicker extends StatelessWidget {
  const _StarPicker({required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (var n = 1; n <= 5; n++)
          Semantics(
            selected: value == n,
            child: IconButton(
              key: ValueKey('rate-star-$n'),
              tooltip: l.rateStar(n),
              iconSize: 40,
              onPressed: () => onChanged(n),
              icon: Icon(
                value != null && n <= value!
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: AppColors.saffron,
              ),
            ),
          ),
      ],
    );
  }
}

class _Thanks extends StatelessWidget {
  const _Thanks({required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ProfileMessage(
      key: const Key('rate-thanks'),
      icon: Icons.check_circle,
      title: l.rateThanksTitle,
      body: l.rateThanksBody,
      action: FilledButton(
        key: const Key('rate-done'),
        style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
        onPressed: onDone,
        child: Text(l.rateBackToOrder),
      ),
    );
  }
}

/// Read-only: "You reviewed this order". No editing (reviews are final).
class _Reviewed extends StatelessWidget {
  const _Reviewed({required this.review});
  final Review? review;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = review;
    return Column(
      key: const Key('rate-reviewed'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.verified_user, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l.rateReviewedTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (r != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  label: l.rateStar(r.rating.clamp(1, 5)),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(
                            i <= r.rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 20,
                            color: AppColors.saffron,
                          ),
                      ],
                    ),
                  ),
                ),
                Text(
                  starLabel(l, r.rating.clamp(1, 5)),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _gold,
                  ),
                ),
                Text(
                  DateFormat.yMMMd(l.localeName).format(r.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (r.highlights.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in r.highlights)
                  InfoPill(text: highlightLabel(l, k), icon: Icons.check),
              ],
            ),
          ],
          if (r.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '“${r.comment.trim()}”',
              key: const Key('rate-reviewed-comment'),
              style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 16),
            ),
          ],
        ],
      ],
    );
  }
}
