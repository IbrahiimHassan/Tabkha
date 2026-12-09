import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../home_filter.dart';
import 'home_labels.dart';

enum HomeFilterSection { diet, allergens, price, rating, distance }

/// Opens the filters sheet (Home and Search). [only] shows one section (a
/// Home chip); null shows all. Changes apply as they are made; sliders apply
/// when the drag ends. With [resultCount] the button reads "Show N results".
Future<void> showFiltersSheet(
  BuildContext context, {
  required Listenable listenable,
  required HomeFilters Function() filters,
  required ValueChanged<HomeFilters> onChanged,
  HomeFilterSection? only,
  int Function()? resultCount,
  VoidCallback? onOpenPreferences,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Colors.white,
  builder: (_) => FiltersSheet(
    listenable: listenable,
    filters: filters,
    onChanged: onChanged,
    only: only,
    resultCount: resultCount,
    onOpenPreferences: onOpenPreferences,
  ),
);

class FiltersSheet extends StatelessWidget {
  const FiltersSheet({
    super.key,
    required this.listenable,
    required this.filters,
    required this.onChanged,
    this.only,
    this.resultCount,
    this.onOpenPreferences,
  });

  final Listenable listenable;
  final HomeFilters Function() filters;
  final ValueChanged<HomeFilters> onChanged;
  final HomeFilterSection? only;
  final int Function()? resultCount;
  final VoidCallback? onOpenPreferences;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final f = filters();
        bool show(HomeFilterSection s) => only == null || only == s;
        final count = resultCount?.call();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                l.filtersTitle,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              key: const Key('filters-active'),
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                l.filtersActive(f.activeCount),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          key: const Key('filters-reset'),
                          onPressed: f.activeCount == 0
                              ? null
                              : () => onChanged(f.reset()),
                          icon: const Icon(Icons.restart_alt, size: 18),
                          label: Text(l.filtersReset),
                        ),
                      ],
                    ),
                    if (onOpenPreferences != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('filters-open-preferences'),
                          onPressed: onOpenPreferences,
                          icon: const Icon(Icons.tune, size: 18),
                          label: Text(l.filtersMyPreferences),
                        ),
                      ),
                    if (show(HomeFilterSection.diet))
                      _Section(
                        title: l.homeFilterDiet,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final d in kDietOptions)
                              ChoiceChip(
                                key: ValueKey('filter-diet-$d'),
                                label: Text(dietLabel(l, d)),
                                selected: f.diet == d,
                                onSelected: (on) => onChanged(
                                  f.copyWith(diet: () => on ? d : null),
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (show(HomeFilterSection.allergens))
                      _Section(
                        title: l.filtersExclude,
                        trailing: f.avoidAllergens.isEmpty
                            ? null
                            : l.filtersExcluded(f.avoidAllergens.length),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final a in kAllergenOptions)
                              FilterChip(
                                key: ValueKey('home-allergen-$a'),
                                label: Text(allergenLabel(l, a)),
                                selected: f.avoidAllergens.contains(a),
                                showCheckmark: false,
                                avatar: f.avoidAllergens.contains(a)
                                    ? const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: AppColors.error,
                                      )
                                    : null,
                                selectedColor: AppColors.errorContainer,
                                labelStyle: TextStyle(
                                  color: f.avoidAllergens.contains(a)
                                      ? AppColors.error
                                      : null,
                                ),
                                onSelected: (_) =>
                                    onChanged(f.toggleAllergen(a)),
                              ),
                          ],
                        ),
                      ),
                    if (show(HomeFilterSection.price))
                      _PriceSection(filters: f, onChanged: onChanged),
                    if (show(HomeFilterSection.rating))
                      _Section(
                        title: l.filtersMinRating,
                        trailing: f.minRating == null
                            ? l.filtersRatingAny
                            : l.filtersRatingAtLeast(
                                formatNumber(l, f.minRating!, '0.0'),
                              ),
                        child: _StarPicker(
                          value: f.minRating?.round(),
                          onChanged: (n) => onChanged(
                            f.copyWith(minRating: () => n?.toDouble()),
                          ),
                        ),
                      ),
                    if (show(HomeFilterSection.distance))
                      _DistanceSection(filters: f, onChanged: onChanged),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: FilledButton(
                key: Key(
                  count == null ? 'home-filters-done' : 'filters-show-results',
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: count == null
                    ? Text(l.homeDone)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              l.filtersShowResults(count),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});
  final String title;
  final String? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  trailing!,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

/// The ends of the slider mean "no limit" (stored as null).
RangeValues _priceValues(HomeFilters f) =>
    RangeValues(f.minPrice ?? kPriceSliderMin, f.maxPrice ?? kPriceSliderMax);

class _PriceSection extends StatefulWidget {
  const _PriceSection({required this.filters, required this.onChanged});
  final HomeFilters filters;
  final ValueChanged<HomeFilters> onChanged;

  @override
  State<_PriceSection> createState() => _PriceSectionState();
}

class _PriceSectionState extends State<_PriceSection> {
  RangeValues? _dragging;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = _dragging ?? _priceValues(widget.filters);
    final min = v.start <= kPriceSliderMin ? null : v.start;
    final max = v.end >= kPriceSliderMax ? null : v.end;
    return _Section(
      title: l.homeFilterPrice,
      trailing: priceRangeText(l, min, max, any: l.filtersPriceAny),
      child: Column(
        children: [
          RangeSlider(
            key: const Key('filter-price-slider'),
            min: kPriceSliderMin,
            max: kPriceSliderMax,
            divisions: ((kPriceSliderMax - kPriceSliderMin) / kPriceSliderStep)
                .round(),
            values: v,
            labels: RangeLabels(
              formatNumber(l, v.start),
              formatNumber(l, v.end),
            ),
            onChanged: (r) => setState(() => _dragging = r),
            onChangeEnd: (r) {
              setState(() => _dragging = null);
              widget.onChanged(
                widget.filters.copyWith(
                  minPrice: () => r.start <= kPriceSliderMin ? null : r.start,
                  maxPrice: () => r.end >= kPriceSliderMax ? null : r.end,
                ),
              );
            },
          ),
          _Ends(
            start: l.homePrice(formatNumber(l, kPriceSliderMin)),
            end: l.filtersPriceMaxEnd(formatNumber(l, kPriceSliderMax)),
          ),
        ],
      ),
    );
  }
}

class _DistanceSection extends StatefulWidget {
  const _DistanceSection({required this.filters, required this.onChanged});
  final HomeFilters filters;
  final ValueChanged<HomeFilters> onChanged;

  @override
  State<_DistanceSection> createState() => _DistanceSectionState();
}

class _DistanceSectionState extends State<_DistanceSection> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final km = (_dragging ?? widget.filters.maxDistanceKm)
        .clamp(kDistanceSliderMin, kDistanceSliderMax)
        .toDouble();
    return _Section(
      title: l.filtersMaxDistance,
      trailing: l.homeDistanceKm(formatNumber(l, km)),
      child: Column(
        children: [
          Slider(
            key: const Key('filter-distance-slider'),
            min: kDistanceSliderMin,
            max: kDistanceSliderMax,
            divisions: (kDistanceSliderMax - kDistanceSliderMin).round(),
            value: km,
            label: l.homeDistanceKm(formatNumber(l, km)),
            onChanged: (v) => setState(() => _dragging = v),
            onChangeEnd: (v) {
              setState(() => _dragging = null);
              widget.onChanged(
                widget.filters.copyWith(maxDistanceKm: v.roundToDouble()),
              );
            },
          ),
          _Ends(
            start: l.homeDistanceKm(formatNumber(l, kDistanceSliderMin)),
            end: l.homeDistanceKm(formatNumber(l, kDistanceSliderMax)),
          ),
        ],
      ),
    );
  }
}

class _Ends extends StatelessWidget {
  const _Ends({required this.start, required this.end});
  final String start;
  final String end;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          start,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        Text(
          end,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

/// Five stars; tapping n sets "n and up", tapping the current one clears it.
class _StarPicker extends StatelessWidget {
  const _StarPicker({required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var n = 1; n <= 5; n++)
          Semantics(
            button: true,
            selected: value == n,
            label: l.filtersStarLabel(n),
            child: ExcludeSemantics(
              child: Material(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  key: ValueKey('filter-star-$n'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onChanged(value == n ? null : n),
                  child: SizedBox(
                    width: 48,
                    height: 44,
                    child: Icon(
                      value != null && n <= value!
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: value != null && n <= value!
                          ? AppColors.saffron
                          : AppColors.outline,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
