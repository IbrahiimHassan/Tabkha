import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendor_stats/vendor_stats_repository.dart';
import '../../../services/location/device_location_source.dart';
import '../../auth/auth_controller.dart';
import '../home_filter.dart';
import '../location_source.dart';
import '../nearby_cooks_source.dart';
import '../search_controller.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/home_labels.dart';
import '../widgets/home_widgets.dart' show CookTile;
import '../widgets/profile_widgets.dart' show ProfileMessage;
import '../widgets/shared_widgets.dart';

/// AL-5 Search: dishes or cooks near the customer, with filters and sort.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.args = const SearchArgs(),
    this.location,
  });
  final SearchArgs args;

  /// Defaults to the device GPS. Tests pass a fake.
  final LocationSource? location;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final SearchScreenController _search;
  late final TextEditingController _query;

  @override
  void initState() {
    super.initState();
    PreferencesRepository? prefs;
    try {
      prefs = context.read<PreferencesRepository>();
    } on ProviderNotFoundException {
      prefs = null;
    }
    _search = SearchScreenController(
      location: widget.location ?? const DeviceLocationSource(),
      nearby: context.read<NearbyCooksSource>(),
      dishes: context.read<DishRepository>(),
      stats: context.read<VendorStatsRepository>(),
      preferences: prefs,
      uid: context.read<AuthController>().session.user?.uid,
      initialFilters: widget.args.filters,
    )..load();
    _query = TextEditingController(text: widget.args.filters?.query ?? '')
      ..addListener(() => _search.setQuery(_query.text));
    if (widget.args.openFilters) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openFilters();
      });
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _search.dispose();
    super.dispose();
  }

  void _openFilters() => showFiltersSheet(
    context,
    listenable: _search,
    filters: () => _search.filters,
    onChanged: _search.setFilters,
    resultCount: () => _search.resultCount,
    onOpenPreferences: () async {
      Navigator.of(context).pop();
      final saved = await context.pushNamed<bool>(AppRoutes.preferences);
      if (saved == true) await _search.reapplyPreferences();
    },
  );

  String _sortLabel(AppLocalizations l, SearchSort s) => switch (s) {
    SearchSort.nearest => l.searchSortNearest,
    SearchSort.rating => l.searchSortRating,
    SearchSort.price => l.searchSortPrice,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64,
        titleSpacing: 0,
        title: Text(
          l.searchTitle,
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
      body: ListenableBuilder(
        listenable: _search,
        builder: (context, _) {
          final s = _search;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: CustomScrollView(
                key: const Key('search-list'),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                    sliver: SliverList.list(
                      children: [
                        TextField(
                          key: const Key('search-field'),
                          controller: _query,
                          autofocus: !widget.args.openFilters,
                          textInputAction: TextInputAction.search,
                          onTapOutside: (_) => FocusScope.of(context).unfocus(),
                          decoration: InputDecoration(
                            hintText: l.homeSearchHint,
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppColors.outline,
                            ),
                            suffixIcon: _query.text.isEmpty
                                ? null
                                : IconButton(
                                    key: const Key('search-clear'),
                                    tooltip: l.searchClear,
                                    onPressed: _query.clear,
                                    icon: const Icon(Icons.cancel_outlined),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<SearchTab>(
                          key: const Key('search-tabs'),
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: SearchTab.dishes,
                              icon: const Icon(Icons.restaurant_menu, size: 18),
                              label: Text(
                                l.searchTabDishes,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment(
                              value: SearchTab.cooks,
                              icon: const Icon(
                                Icons.soup_kitchen_outlined,
                                size: 18,
                              ),
                              label: Text(
                                l.searchTabCooks,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ],
                          selected: {s.tab},
                          onSelectionChanged: (v) => s.setTab(v.first),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            FilledButton.icon(
                              key: const Key('search-filters'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: s.status == SearchStatus.ready
                                  ? _openFilters
                                  : null,
                              icon: const Icon(Icons.tune, size: 18),
                              label: Text(
                                l.searchFiltersButton(s.filters.activeCount),
                              ),
                            ),
                            PopupMenuButton<SearchSort>(
                              key: const Key('search-sort'),
                              initialValue: s.sort,
                              onSelected: s.setSort,
                              itemBuilder: (_) => [
                                for (final o in SearchSort.values)
                                  PopupMenuItem(
                                    key: ValueKey('search-sort-${o.name}'),
                                    value: o,
                                    child: Text(_sortLabel(l, o)),
                                  ),
                              ],
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                ),
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: AppColors.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.sort, size: 18),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        l.searchSort(_sortLabel(l, s.sort)),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.expand_more, size: 18),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ..._results(context, s),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _results(BuildContext context, SearchScreenController s) {
    final l = AppLocalizations.of(context);
    Widget padded(Widget child) => SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
      sliver: SliverToBoxAdapter(child: child),
    );
    switch (s.status) {
      case SearchStatus.loading:
        return [
          padded(
            Semantics(
              key: const Key('search-loading'),
              label: l.searchLoading,
              liveRegion: true,
              child: const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
        ];
      case SearchStatus.error:
        return [
          padded(
            ProfileMessage(
              key: const Key('search-error'),
              error: true,
              icon: Icons.warning_amber_rounded,
              title: l.homeErrorTitle,
              body: l.searchError,
              action: OutlinedButton(
                key: const Key('search-retry'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 48),
                  backgroundColor: Colors.white,
                ),
                onPressed: s.load,
                child: Text(l.homeRetry),
              ),
            ),
          ),
        ];
      case SearchStatus.ready:
        final count = s.resultCount;
        if (count == 0) {
          return [
            padded(
              ProfileMessage(
                key: const Key('search-empty'),
                icon: Icons.search_off,
                title: l.searchEmptyTitle,
                body: l.searchEmptyBody,
                action: s.filters.activeCount == 0
                    ? null
                    : FilledButton(
                        key: const Key('search-empty-reset'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(140, 48),
                        ),
                        onPressed: () => s.setFilters(s.filters.reset()),
                        child: Text(l.filtersReset),
                      ),
              ),
            ),
          ];
        }
        final header = Semantics(
          liveRegion: true,
          child: Text(
            l.searchResultsCount(count),
            key: const Key('search-count'),
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
        );
        if (s.tab == SearchTab.dishes) {
          final results = s.dishResults;
          return [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
              sliver: SliverList.builder(
                itemCount: results.length + 1,
                itemBuilder: (context, i) => i == 0
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: header,
                      )
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _DishResultCard(
                          key: ValueKey(
                            'search-dish-${results[i - 1].dish.id}',
                          ),
                          result: results[i - 1],
                        ),
                      ),
              ),
            ),
          ];
        }
        final cooks = s.cookResults;
        return [
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
            sliver: SliverList.builder(
              itemCount: cooks.length + 1,
              itemBuilder: (context, i) => i == 0
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: header,
                    )
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: CookTile(
                        key: ValueKey('search-cook-${cooks[i - 1].vendor.uid}'),
                        card: cooks[i - 1],
                        onTap: () => context.pushNamed(
                          AppRoutes.cookProfile,
                          pathParameters: {'vendorId': cooks[i - 1].vendor.uid},
                          extra: cooks[i - 1].distanceKm,
                        ),
                      ),
                    ),
            ),
          ),
        ];
    }
  }
}

/// One dish in the Dishes tab.
class _DishResultCard extends StatelessWidget {
  const _DishResultCard({super.key, required this.result});
  final DishResult result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = result.dish;
    final desc = l.localeName == 'ar' && d.descAr.isNotEmpty
        ? d.descAr
        : d.descEn;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.onSurfaceVariant,
    );
    return Material(
      color: Colors.white,
      borderRadius: kCardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(
          AppRoutes.dishDetails,
          pathParameters: {'dishId': d.id},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                LayoutBuilder(
                  builder: (context, box) => PhotoThumb(
                    url: d.photoUrl,
                    width: box.maxWidth,
                    height: 150,
                    icon: Icons.restaurant,
                  ),
                ),
                if (result.rating != null)
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: AppColors.saffron,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            l.homeRating(
                              formatNumber(l, result.rating!),
                              result.ratingCount,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          dishTitle(l, d),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        priceText(l, d.price),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(
                        Icons.soup_kitchen_outlined,
                        size: 16,
                        color: AppColors.herb,
                      ),
                      Text(
                        result.vendor.kitchenName,
                        style: muted?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      InfoPill(
                        text: l.homeVerified,
                        icon: Icons.verified_outlined,
                      ),
                      Text(distanceText(l, result.distanceKm), style: muted),
                      if (result.matchesTaste)
                        InfoPill(
                          key: ValueKey('taste-${d.id}'),
                          text: l.searchMatchesTaste,
                          icon: Icons.favorite_border,
                          background: const Color(0xFFFFF0D9),
                          foreground: const Color(0xFF7A4B00),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
