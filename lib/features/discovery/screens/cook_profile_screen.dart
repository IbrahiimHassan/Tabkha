import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/reviews/review_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendor_stats/vendor_stats_repository.dart';
import '../../../services/location/device_location_source.dart';
import '../../cart/cart_controller.dart';
import '../../cart/screens/cart_screen.dart' show addDishToCart;
import '../cook_profile_controller.dart';
import '../dish_details_controller.dart' show FromCookProfile;
import '../kitchen_hours.dart';
import '../kitchen_source.dart';
import '../location_source.dart';
import '../widgets/home_labels.dart';
import '../widgets/profile_widgets.dart';
import '../widgets/shared_widgets.dart';

/// AL-6 Cook Profile: one verified kitchen, today's menu, reviews, about.
class CookProfileScreen extends StatefulWidget {
  const CookProfileScreen({
    super.key,
    required this.vendorId,
    this.distanceKm,
    this.location,
    this.now,
  });

  final String vendorId;

  /// From Customer Home; when null the screen asks [location] (GPS).
  final double? distanceKm;
  final LocationSource? location;

  /// Clock for the order cutoff; tests pass a fixed time.
  final DateTime Function()? now;

  @override
  State<CookProfileScreen> createState() => _CookProfileScreenState();
}

class _CookProfileScreenState extends State<CookProfileScreen>
    with SingleTickerProviderStateMixin {
  late final CookProfileController _profile;
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void initState() {
    super.initState();
    _profile = CookProfileController(
      vendorId: widget.vendorId,
      kitchens: context.read<KitchenSource>(),
      dishes: context.read<DishRepository>(),
      stats: context.read<VendorStatsRepository>(),
      reviews: context.read<ReviewRepository>(),
      location: widget.distanceKm == null
          ? widget.location ?? const DeviceLocationSource()
          : null,
      distanceKm: widget.distanceKm,
    )..load();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChangeNotifierProvider.value(
      value: _profile,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          titleSpacing: 0,
          title: Text(
            l.cookProfileTitle,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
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
        body: Consumer<CookProfileController>(
          builder: (context, p, _) => switch (p.status) {
            ProfileStatus.loading => Semantics(
              key: const Key('profile-loading'),
              label: l.cookLoading,
              liveRegion: true,
              child: const Center(child: CircularProgressIndicator()),
            ),
            ProfileStatus.unavailable => _Centered(
              child: ProfileMessage(
                key: const Key('profile-unavailable'),
                icon: Icons.storefront_outlined,
                title: l.cookUnavailableTitle,
                body: l.cookUnavailableBody,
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
            ProfileStatus.error => _Centered(
              child: ProfileMessage(
                key: const Key('profile-error'),
                error: true,
                icon: Icons.warning_amber_rounded,
                title: l.homeErrorTitle,
                body: l.cookErrorBody,
                action: OutlinedButton(
                  key: const Key('profile-retry'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 48),
                    backgroundColor: Colors.white,
                  ),
                  onPressed: p.load,
                  child: Text(l.homeRetry),
                ),
              ),
            ),
            ProfileStatus.ready => _Loaded(
              profile: p,
              tabs: _tabs,
              now: (widget.now ?? DateTime.now)(),
            ),
          },
        ),
        bottomNavigationBar: const _ViewCartBar(),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    ),
  );
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.profile, required this.tabs, required this.now});
  final CookProfileController profile;
  final TabController tabs;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = profile.vendor!;
    final stats = profile.vendorStats;
    final rated = stats != null && stats.ratingCount > 0;
    final closed = KitchenHours.isClosedForToday(v.cutoffTime, now);
    final cutoff = KitchenHours.parse(v.cutoffTime);
    final cutoffText = cutoff == null
        ? v.cutoffTime
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay(hour: cutoff.hour, minute: cutoff.minute),
          );
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: AppColors.onSurfaceVariant,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          key: const Key('profile-list'),
          padding: const EdgeInsetsDirectional.only(bottom: 24),
          children: [
            _Hero(vendor: v),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          v.kitchenName,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InfoPill(
                        text: l.homeVerified,
                        icon: Icons.verified_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: AppColors.saffron,
                      ),
                      if (rated)
                        Semantics(
                          label: l.homeRatingLabel(
                            formatNumber(l, stats.ratingAvg),
                            stats.ratingCount,
                          ),
                          child: ExcludeSemantics(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: formatNumber(l, stats.ratingAvg),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        ' (${l.cookReviewsCount(stats.ratingCount)})',
                                    style: muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        Text(
                          l.homeNewCook,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      if (profile.distanceKm != null) ...[
                        ExcludeSemantics(child: Text('•', style: muted)),
                        const Icon(
                          Icons.near_me_outlined,
                          size: 16,
                          color: AppColors.onSurfaceVariant,
                        ),
                        Text(
                          l.cookDistanceAway(
                            formatNumber(
                              l,
                              profile.distanceKm! < 0.1
                                  ? 0.1
                                  : profile.distanceKm!,
                            ),
                          ),
                          style: muted,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    closed ? l.cookClosedToday : l.cookAcceptingOrders,
                    key: const Key('profile-open-status'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: closed ? AppColors.error : AppColors.herb,
                    ),
                  ),
                  if (v.bio.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(v.bio.trim(), style: theme.textTheme.bodyLarge),
                  ],
                  const SizedBox(height: 16),
                  ProfileCard(
                    child: Column(
                      children: [
                        InfoRow(
                          icon: Icons.soup_kitchen_outlined,
                          title: l.cookCapacityTitle,
                          trailing: InfoPill(
                            text: l.homeCapacity(v.dailyCapacity),
                            background: const Color(0xFFFFF0D9),
                            foreground: const Color(0xFF7A4B00),
                          ),
                          body: l.cookCapacityBody,
                        ),
                        const SizedBox(height: 16),
                        InfoRow(
                          key: const Key('profile-deadline'),
                          icon: Icons.schedule,
                          title: l.cookDeadlineTitle,
                          body: closed
                              ? l.cookClosedBody
                              : l.cookDeadlineBody(cutoffText),
                          bodyColor: closed
                              ? AppColors.error
                              : AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        InfoRow(
                          icon: Icons.delivery_dining_outlined,
                          title: l.cookDeliveryTitle,
                          body: l.cookDeliveryBody,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ReviewSummaryCard(
                    summary: stats?.reviewSummary,
                    ratingCount: stats?.ratingCount ?? 0,
                  ),
                  const SizedBox(height: 16),
                  TabBar(
                    controller: tabs,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.onSurfaceVariant,
                    indicatorColor: AppColors.primary,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    dividerColor: AppColors.outlineVariant,
                    // Scrolls instead of wrapping when Arabic or large text
                    // makes the labels wider than the screen.
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(
                        key: const Key('profile-tab-menu'),
                        child: _TabLabel(
                          l.cookTabWithCount(
                            l.cookTabMenu,
                            profile.menu.length,
                          ),
                        ),
                      ),
                      Tab(
                        key: const Key('profile-tab-reviews'),
                        child: _TabLabel(
                          l.cookTabWithCount(
                            l.cookTabReviews,
                            profile.reviewList.length,
                          ),
                        ),
                      ),
                      Tab(
                        key: const Key('profile-tab-about'),
                        child: _TabLabel(l.cookTabAbout),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...switch (tabs.index) {
                    0 => _menu(context, profile, closed),
                    1 => _reviews(context, profile),
                    _ => [_About(vendor: v, cutoffText: cutoffText)],
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _menu(
    BuildContext context,
    CookProfileController p,
    bool closed,
  ) {
    final l = AppLocalizations.of(context);
    if (p.menu.isEmpty) {
      return [
        ProfileMessage(
          key: const Key('profile-menu-empty'),
          icon: Icons.no_meals_outlined,
          title: l.cookMenuEmptyTitle,
          body: l.cookMenuEmptyBody,
        ),
      ];
    }
    return [
      if (closed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ProfileCard(
            key: const Key('profile-closed-banner'),
            color: AppColors.errorContainer.withValues(alpha: 0.5),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule, color: AppColors.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.cookClosedBody,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      for (final d in p.menu)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MenuDishCard(
            key: ValueKey('menu-${d.id}'),
            dish: d,
            closed: closed,
            onTap: () => context.pushNamed(
              AppRoutes.dishDetails,
              pathParameters: {'dishId': d.id},
              extra: FromCookProfile(p.vendor!.uid),
            ),
            onAdd: () => _add(context, d, p.vendor!),
          ),
        ),
    ];
  }

  Future<void> _add(BuildContext context, Dish dish, Vendor vendor) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await addDishToCart(context, dish, vendor);
    final text = switch (result) {
      AddToCartResult.added => l.cookAdded(dishTitle(l, dish)),
      AddToCartResult.limitReached => l.cookAddLimit,
      AddToCartResult.unavailable => l.cookAddFailed,
      AddToCartResult.differentCook =>
        null, // Customer kept their current cart.
    };
    if (text == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
      );
  }

  List<Widget> _reviews(BuildContext context, CookProfileController p) {
    final l = AppLocalizations.of(context);
    if (p.reviewsFailed) {
      return [
        ProfileMessage(
          key: const Key('profile-reviews-error'),
          error: true,
          icon: Icons.warning_amber_rounded,
          title: l.cookReviewsError,
          body: '',
          action: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(120, 48),
              backgroundColor: Colors.white,
            ),
            onPressed: p.reloadReviews,
            child: Text(l.homeRetry),
          ),
        ),
      ];
    }
    if (p.reviewList.isEmpty) {
      return [
        ProfileMessage(
          key: const Key('profile-reviews-empty'),
          icon: Icons.rate_review_outlined,
          title: l.cookReviewsEmptyTitle,
          body: l.cookReviewsEmptyBody,
        ),
      ];
    }
    return [
      for (final r in p.reviewList)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ReviewTile(key: ValueKey('review-${r.id}'), review: r),
        ),
    ];
  }
}

/// One line, never wrapped: the tab bar scrolls when labels don't fit.
class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, maxLines: 1, softWrap: false),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.vendor});
  final Vendor vendor;

  @override
  Widget build(BuildContext context) {
    final photo = vendor.kitchenPhotoUrls.isEmpty
        ? null
        : vendor.kitchenPhotoUrls.first;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, c) =>
                PhotoThumb(url: photo, width: c.maxWidth, height: 200),
          ),
          if (vendor.address.trim().isNotEmpty)
            PositionedDirectional(
              start: 12,
              bottom: 12,
              end: 12,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          vendor.address.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.vendor, required this.cutoffText});
  final Vendor vendor;
  final String cutoffText;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ProfileCard(
      key: const Key('profile-about'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vendor.bio.trim().isNotEmpty) ...[
            InfoRow(
              icon: Icons.favorite_border,
              title: l.cookAboutBio,
              body: vendor.bio.trim(),
            ),
            const SizedBox(height: 16),
          ],
          if (vendor.address.trim().isNotEmpty) ...[
            InfoRow(
              icon: Icons.location_on_outlined,
              title: l.cookAboutAddress,
              body: vendor.address.trim(),
            ),
            const SizedBox(height: 16),
          ],
          InfoRow(
            icon: Icons.verified_outlined,
            title: l.cookAboutVerified,
            body: l.homeCapacity(vendor.dailyCapacity),
          ),
          const SizedBox(height: 16),
          InfoRow(
            icon: Icons.schedule,
            title: l.cookDeadlineTitle,
            body: l.cookDeadlineBody(cutoffText),
          ),
          if (vendor.hygienePledge) ...[
            const SizedBox(height: 16),
            InfoRow(
              key: const Key('profile-pledge'),
              icon: Icons.clean_hands_outlined,
              title: l.cookAboutPledge,
              body: l.cookCapacityBody,
            ),
          ],
        ],
      ),
    );
  }
}

/// "View cart" once the cart has anything in it (Islam's CartController).
class _ViewCartBar extends StatelessWidget {
  const _ViewCartBar();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = context.watch<CartController>().state;
    if (state.isEmpty) return const SizedBox.shrink();
    final total = priceText(l, state.totalCents / 100);
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Semantics(
        button: true,
        label: l.cookViewCartLabel(state.quantity, total),
        child: ExcludeSemantics(
          child: FilledButton(
            key: const Key('profile-view-cart'),
            onPressed: () => context.pushNamed(AppRoutes.cart),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: Colors.white24,
                  child: Text(
                    '${state.quantity}',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l.cookViewCart, overflow: TextOverflow.ellipsis),
                ),
                Text(total),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
