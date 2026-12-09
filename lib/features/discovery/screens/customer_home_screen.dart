import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/recommendations/recommendation_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendor_stats/vendor_stats_repository.dart';
import '../../../core/widgets/tabkha_logo.dart';
import '../../../services/location/device_location_source.dart';
import '../../auth/auth_controller.dart';
import '../../cart/cart_controller.dart';
import '../../orders/widgets/active_order_tracking.dart';
import '../../orders/widgets/mock_order_tools.dart';
import '../../orders/widgets/order_history_labels.dart';
import '../../orders/widgets/stitch_business_widgets.dart';
import '../customer_home_controller.dart';
import '../location_source.dart';
import '../nearby_cooks_source.dart';
import '../recommendation_refresher.dart';
import '../search_controller.dart' show SearchArgs;
import '../widgets/filter_sheet.dart';
import '../widgets/home_labels.dart';
import '../widgets/home_widgets.dart';

/// AL-4 Customer Home: verified cooks near the customer, filters, For You.
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key, this.location});

  /// Defaults to the device GPS. Tests pass a fake.
  final LocationSource? location;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late final CustomerHomeController _home;

  @override
  void initState() {
    super.initState();
    PreferencesRepository? prefs;
    try {
      prefs = context.read<PreferencesRepository>();
    } on ProviderNotFoundException {
      prefs = null; // Provided once AL-5 (saved preferences) lands.
    }
    RecommendationRefresher? refresher;
    try {
      refresher = context.read<RecommendationRefresher>();
    } on ProviderNotFoundException {
      refresher = null; // No background refresh (screen tests).
    }
    _home = CustomerHomeController(
      location: widget.location ?? const DeviceLocationSource(),
      nearby: context.read<NearbyCooksSource>(),
      dishes: context.read<DishRepository>(),
      stats: context.read<VendorStatsRepository>(),
      recommendations: context.read<RecommendationRepository>(),
      preferences: prefs,
      uid: context.read<AuthController>().session.user?.uid,
      refresher: refresher,
    )..load();
  }

  @override
  void dispose() {
    _home.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChangeNotifierProvider.value(
      value: _home,
      child: Scaffold(
        bottomNavigationBar: const StitchBusinessNavigation(
          customer: true,
          selected: AppRoutes.customerHome,
        ),
        appBar: AppBar(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          toolbarHeight: 64,
          titleSpacing: 16,
          title: Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.surface,
                child: TabkhaLogo(size: 26),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.customerHomeTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l.homeBrand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('home-order-history'),
              tooltip: orderHistoryTitle(context),
              icon: const Icon(Icons.receipt_long_outlined),
              onPressed: () => context.pushNamed(AppRoutes.orderHistory),
            ),
            IconButton(
              tooltip: l.homeSearchTooltip,
              icon: const Icon(Icons.search),
              onPressed: () => openSearch(context, _home),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: IconButton(
                key: const Key('profile-button'),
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
        body: const _HomeBody(),
      ),
    );
  }
}

/// Opens Search (AL-5) with Home's current filters.
void openSearch(
  BuildContext context,
  CustomerHomeController home, {
  bool openFilters = false,
}) => context.pushNamed(
  AppRoutes.search,
  extra: SearchArgs(filters: home.filters, openFilters: openFilters),
);

/// Opens Preferences; saved changes are applied to Home when it returns.
Future<void> openPreferences(
  BuildContext context,
  CustomerHomeController home,
) async {
  final saved = await context.pushNamed<bool>(AppRoutes.preferences);
  if (saved == true) await home.reapplyPreferences();
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final home = context.watch<CustomerHomeController>();
    final f = home.filters;
    final user = context.watch<AuthController>().session.user;
    final firstName = (user?.name ?? '').trim().split(RegExp(r'\s+')).first;

    void openFilters(HomeFilterSection only) => showFiltersSheet(
      context,
      listenable: home,
      filters: () => home.filters,
      onChanged: home.setFilters,
      only: only,
      onOpenPreferences: () {
        Navigator.of(context).pop();
        openPreferences(context, home);
      },
    );

    return Column(
      children: [
        if (home.offline) const OfflineBanner(),
        if (home.refreshing) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => home.load(relocate: true),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  key: const Key('home-list'),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                  children: [
                    _TopRow(usingDefault: home.usingDefaultLocation),
                    const ActiveOrderTracking(),
                    const MockOrderTools(),
                    const SizedBox(height: 20),
                    Text(
                      firstName.isEmpty
                          ? l.homeGreetingNoName
                          : l.homeGreeting(firstName),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.homeSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          // Opens Search; Home no longer filters by text.
                          child: TextField(
                            key: const Key('home-search'),
                            readOnly: true,
                            canRequestFocus: false,
                            onTap: () => openSearch(context, home),
                            decoration: InputDecoration(
                              hintText: l.homeSearchHint,
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.outline,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          key: const Key('home-all-filters'),
                          tooltip: l.homeAllFilters,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.onSurface,
                            minimumSize: const Size(56, 56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () =>
                              openSearch(context, home, openFilters: true),
                          icon: Badge(
                            isLabelVisible: f.hasNarrowingFilters,
                            backgroundColor: AppColors.primary,
                            smallSize: 8,
                            child: const Icon(Icons.tune),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (section, label, active) in [
                            (
                              HomeFilterSection.diet,
                              dietChipLabel(l, f),
                              f.diet != null,
                            ),
                            (
                              HomeFilterSection.allergens,
                              allergenChipLabel(l, f),
                              f.avoidAllergens.isNotEmpty,
                            ),
                            (
                              HomeFilterSection.price,
                              priceChipLabel(l, f),
                              f.hasPriceRange,
                            ),
                            (
                              HomeFilterSection.rating,
                              ratingChipLabel(l, f),
                              f.minRating != null,
                            ),
                            (
                              HomeFilterSection.distance,
                              distanceChipLabel(l, f),
                              true,
                            ),
                          ])
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: HomeFilterChip(
                                key: Key('home-chip-${section.name}'),
                                label: label,
                                active: active,
                                onTap: () => openFilters(section),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionHeader(
                      title: l.homeForYou,
                      icon: Icons.auto_awesome,
                      trailing: TextButton.icon(
                        key: const Key('home-personalize'),
                        onPressed: () => openPreferences(context, home),
                        icon: const Icon(Icons.tune, size: 18),
                        label: Text(l.homePersonalize),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ForYouRow(home: home),
                    const SizedBox(height: 24),
                    _SectionHeader(
                      title: l.homeCooksTitle,
                      subtitle: l.homeCooksSubtitle,
                    ),
                    const SizedBox(height: 12),
                    ..._cooks(context, home),
                    if (kDebugMode &&
                        context.watch<CartController>().initialCart != null)
                      const _LoadTestCartButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _cooks(BuildContext context, CustomerHomeController home) {
    switch (home.status) {
      case HomeStatus.loading:
        return const [HomeLoadingSkeleton()];
      case HomeStatus.error:
        return [HomeErrorState(onRetry: home.retry)];
      case HomeStatus.ready:
        final f = home.filters;
        if (home.cooks.isEmpty) {
          return [
            HomeEmptyState(
              filtered: f.hasNarrowingFilters,
              onWiden: f.canWiden ? home.widenDistance : null,
              onClearFilters: f.hasNarrowingFilters ? home.clearFilters : null,
            ),
          ];
        }
        return [
          for (final c in home.cooks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CookTile(
                key: ValueKey('home-cook-${c.vendor.uid}'),
                card: c,
                onTap: () => context.pushNamed(
                  AppRoutes.cookProfile,
                  pathParameters: {'vendorId': c.vendor.uid},
                  extra: c.distanceKm,
                ),
              ),
            ),
        ];
    }
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({required this.usingDefault});
  final bool usingDefault;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final count = context.watch<CartController>().state.quantity;
    final home = context.read<CustomerHomeController>();
    final circle = IconButton.styleFrom(
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.outlineVariant),
      minimumSize: const Size(48, 48),
    );
    return Row(
      children: [
        Flexible(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Tooltip(
              message: l.homeLocationTooltip,
              child: Material(
                color: Colors.white,
                shape: const StadiumBorder(
                  side: BorderSide(color: AppColors.outlineVariant),
                ),
                child: InkWell(
                  key: const Key('home-location'),
                  customBorder: const StadiumBorder(),
                  onTap: () => home.load(relocate: true),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        12,
                        8,
                        10,
                        8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              usingDefault
                                  ? l.homeLocationDefault
                                  : l.homeLocationCurrent,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(Icons.expand_more, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Visual only until notifications exist.
        IconButton(
          key: const Key('home-notifications'),
          tooltip: l.homeNotifications,
          style: circle,
          onPressed: () {},
          icon: const Icon(Icons.notifications_none),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const Key('cart-button'),
          tooltip: l.homeCartTooltip(count),
          style: circle,
          onPressed: () => context.pushNamed(AppRoutes.cart),
          icon: Badge(
            isLabelVisible: count > 0,
            backgroundColor: AppColors.primary,
            label: Text('$count'),
            child: const Icon(Icons.shopping_bag_outlined),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });
  final Widget? trailing;
  final String title;
  final String? subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.saffron, size: 22),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
    if (trailing == null) return heading;
    return Row(
      children: [
        Expanded(child: heading),
        trailing!,
      ],
    );
  }
}

class _ForYouRow extends StatelessWidget {
  const _ForYouRow({required this.home});
  final CustomerHomeController home;

  @override
  Widget build(BuildContext context) {
    if (home.status == HomeStatus.loading) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
      );
    }
    if (home.forYou.isEmpty) return const ForYouEmpty();
    return SingleChildScrollView(
      key: const Key('home-for-you'),
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in home.forYou)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: ForYouCard(
                key: ValueKey('home-for-you-${item.dish.id}'),
                item: item,
                onTap: () => context.pushNamed(
                  AppRoutes.cookProfile,
                  pathParameters: {'vendorId': item.dish.vendorId},
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Debug-only helper (from the old placeholder) that loads Islam's demo cart.
class _LoadTestCartButton extends StatefulWidget {
  const _LoadTestCartButton();
  @override
  State<_LoadTestCartButton> createState() => _LoadTestCartButtonState();
}

class _LoadTestCartButtonState extends State<_LoadTestCartButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    return Align(
      child: TextButton.icon(
        key: const Key('load-test-cart'),
        icon: const Icon(Icons.shopping_bag_outlined),
        label: Text(AppLocalizations.of(context).checkoutLoadTestCart),
        onPressed: _busy || cart.isLoading || cart.customerId == null
            ? null
            : () async {
                setState(() => _busy = true);
                final uid = cart.customerId;
                await cart.loadTestCart();
                if (!context.mounted) return;
                setState(() => _busy = false);
                if (uid == cart.customerId) context.pushNamed(AppRoutes.cart);
              },
      ),
    );
  }
}
