import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendor_stats/vendor_stats_repository.dart';
import '../../cart/cart_controller.dart';
import '../add_quantity.dart';
import '../dish_details_controller.dart';
import '../kitchen_hours.dart';
import '../kitchen_source.dart';
import '../widgets/dish_widgets.dart';
import '../widgets/home_labels.dart';
import '../widgets/profile_widgets.dart';
import '../widgets/shared_widgets.dart';

/// AL-7 Dish Details: one dish, its cook, allergens, and add-to-cart.
class DishDetailsScreen extends StatefulWidget {
  const DishDetailsScreen({
    super.key,
    required this.dishId,
    this.fromVendorId,
    this.now,
  });

  final String dishId;

  /// Set when opened from that cook's profile: the cook card goes back to it.
  final String? fromVendorId;

  /// Clock for the order cutoff; tests pass a fixed time.
  final DateTime Function()? now;

  @override
  State<DishDetailsScreen> createState() => _DishDetailsScreenState();
}

class _DishDetailsScreenState extends State<DishDetailsScreen> {
  late final DishDetailsController _details = DishDetailsController(
    dishId: widget.dishId,
    kitchens: context.read<KitchenSource>(),
    dishes: context.read<DishRepository>(),
    stats: context.read<VendorStatsRepository>(),
  )..load();
  bool _adding = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  void _openCook(Vendor v) {
    if (widget.fromVendorId == v.uid && context.canPop()) {
      context.pop();
    } else {
      context.pushNamed(
        AppRoutes.cookProfile,
        pathParameters: {'vendorId': v.uid},
      );
    }
  }

  Future<void> _add() async {
    final d = _details.dish!;
    final v = _details.vendor!;
    final count = _details.quantity;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _adding = true);
    final result = await addQuantityToCart(context, d, v, count);
    if (!mounted) return;
    setState(() => _adding = false);
    final text = switch (result) {
      AddToCartResult.added => l.dishAdded(count, dishTitle(l, d)),
      AddToCartResult.limitReached => l.cookAddLimit,
      AddToCartResult.unavailable => l.cookAddFailed,
      AddToCartResult.differentCook => null, // Kept the current cart.
    };
    if (text == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 3),
          action: result == AddToCartResult.unavailable
              ? null
              : SnackBarAction(
                  label: l.cookViewCart,
                  onPressed: () => router.pushNamed(AppRoutes.cart),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChangeNotifierProvider.value(
      value: _details,
      child: Consumer<DishDetailsController>(
        builder: (context, c, _) {
          final ready = c.status == DishStatus.ready;
          final closed =
              ready &&
              KitchenHours.isClosedForToday(
                c.vendor!.cutoffTime,
                (widget.now ?? DateTime.now)(),
              );
          return Scaffold(
            appBar: AppBar(
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              toolbarHeight: 64,
              titleSpacing: 0,
              title: Text(
                l.dishDetailsTitle,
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
            body: switch (c.status) {
              DishStatus.loading => Semantics(
                key: const Key('dish-loading'),
                label: l.dishLoading,
                liveRegion: true,
                child: const Center(child: CircularProgressIndicator()),
              ),
              DishStatus.unavailable => _centered(
                ProfileMessage(
                  key: const Key('dish-unavailable'),
                  icon: Icons.no_meals_outlined,
                  title: l.dishUnavailableTitle,
                  body: l.dishUnavailableBody,
                  action: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(160, 48),
                    ),
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.goNamed(AppRoutes.customerHome),
                    child: Text(l.cookBrowseCooks),
                  ),
                ),
              ),
              DishStatus.error => _centered(
                ProfileMessage(
                  key: const Key('dish-error'),
                  error: true,
                  icon: Icons.warning_amber_rounded,
                  title: l.homeErrorTitle,
                  body: l.dishErrorBody,
                  action: OutlinedButton(
                    key: const Key('dish-retry'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 48),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: c.load,
                    child: Text(l.homeRetry),
                  ),
                ),
              ),
              DishStatus.ready => _body(context, c, closed),
            },
            bottomNavigationBar: ready ? _bottomBar(context, c, closed) : null,
          );
        },
      ),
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

  Widget _body(BuildContext context, DishDetailsController c, bool closed) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = c.dish!;
    final v = c.vendor!;
    final stats = c.vendorStats;
    final rated = stats != null && stats.ratingCount > 0;
    final title = dishTitle(l, d);
    final otherTitle = l.localeName == 'ar' ? d.titleEn : d.titleAr;
    final desc = l.localeName == 'ar' && d.descAr.isNotEmpty
        ? d.descAr
        : d.descEn;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          key: const Key('dish-list'),
          padding: const EdgeInsetsDirectional.only(bottom: 24),
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
              child: LayoutBuilder(
                builder: (context, box) => PhotoThumb(
                  url: d.photoUrl,
                  width: box.maxWidth,
                  height: 220,
                  icon: Icons.restaurant,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (otherTitle.isNotEmpty && otherTitle != title)
                              Text(
                                otherTitle,
                                key: const Key('dish-other-title'),
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        priceText(l, d.price),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(
                        icon: Icons.restaurant,
                        text: l.dishServingsCount(d.servings),
                      ),
                      if (rated)
                        Semantics(
                          label: l.homeRatingLabel(
                            formatNumber(l, stats.ratingAvg),
                            stats.ratingCount,
                          ),
                          child: ExcludeSemantics(
                            child: _Chip(
                              icon: Icons.star_rounded,
                              iconColor: AppColors.saffron,
                              text: l.homeRating(
                                formatNumber(l, stats.ratingAvg),
                                stats.ratingCount,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(desc, style: theme.textTheme.bodyLarge),
                  ],
                  const SizedBox(height: 20),
                  DishCookCard(vendor: v, onTap: () => _openCook(v)),
                  if (d.tags.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Semantics(
                      header: true,
                      child: Text(
                        l.dishTags,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in d.tags)
                          InfoPill(
                            text: tagLabel(l, t),
                            background: AppColors.surface,
                            foreground: AppColors.onSurface,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  AllergenNotice(dish: d),
                  if (closed) ...[
                    const SizedBox(height: 20),
                    ProfileCard(
                      key: const Key('dish-sold-out'),
                      color: AppColors.surface,
                      child: Row(
                        children: [
                          const Icon(Icons.schedule, color: AppColors.error),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.dishSoldOut,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  l.cookClosedBody,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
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

  Widget _bottomBar(
    BuildContext context,
    DishDetailsController c,
    bool closed,
  ) {
    final l = AppLocalizations.of(context);
    final total = priceText(l, c.dish!.price * c.quantity);
    final busy = _adding || context.watch<CartController>().isLoading;
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Row(
          children: [
            QuantityStepper(
              quantity: c.quantity,
              onDecrease: closed || !c.canDecrease ? null : c.decrease,
              onIncrease: closed || !c.canIncrease ? null : c.increase,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                key: const Key('dish-add'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                onPressed: closed || busy ? null : _add,
                icon: Icon(closed ? Icons.block : Icons.shopping_bag_outlined),
                label: Text(
                  closed ? l.dishSoldOut : l.dishAddToCart(total),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.text,
    this.iconColor = AppColors.onSurface,
  });
  final IconData icon;
  final String text;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
