import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../customer_home_controller.dart';
import '../home_filter.dart';
import 'home_labels.dart';

enum HomeFilterSection { diet, allergens, price, rating, distance }

/// Opens the filter sheet. [only] shows a single section (from a chip);
/// null shows all of them (from the filter button). Changes apply live.
Future<void> showHomeFilters(
  BuildContext context,
  CustomerHomeController controller, {
  HomeFilterSection? only,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.background,
  builder: (_) => HomeFilterSheet(controller: controller, only: only),
);

class HomeFilterSheet extends StatelessWidget {
  const HomeFilterSheet({super.key, required this.controller, this.only});
  final CustomerHomeController controller;
  final HomeFilterSection? only;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final f = controller.filters;
        void set(HomeFilters next) => controller.setFilters(next);
        bool show(HomeFilterSection s) => only == null || only == s;
        return SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (show(HomeFilterSection.diet))
                _Section(
                  title: l.homeFilterDiet,
                  children: [
                    _choice(
                      l.homeAny,
                      f.diet == null,
                      () => set(f.copyWith(diet: () => null)),
                    ),
                    for (final d in kDietOptions)
                      _choice(
                        dietLabel(l, d),
                        f.diet == d,
                        () => set(f.copyWith(diet: () => d)),
                      ),
                  ],
                ),
              if (show(HomeFilterSection.allergens))
                _Section(
                  title: l.homeFilterAllergens,
                  hint: l.homeAvoidHint,
                  children: [
                    for (final a in kAllergenOptions)
                      FilterChip(
                        key: ValueKey('home-allergen-$a'),
                        label: Text(allergenLabel(l, a)),
                        selected: f.avoidAllergens.contains(a),
                        onSelected: (_) => set(f.toggleAllergen(a)),
                      ),
                  ],
                ),
              if (show(HomeFilterSection.price))
                _Section(
                  title: l.homeFilterPrice,
                  children: [
                    _choice(
                      l.homeAny,
                      f.maxPrice == null,
                      () => set(f.copyWith(maxPrice: () => null)),
                    ),
                    for (final p in kPriceOptions)
                      _choice(
                        l.homePriceUpTo(formatNumber(l, p, '0.##')),
                        f.maxPrice == p,
                        () => set(f.copyWith(maxPrice: () => p)),
                      ),
                  ],
                ),
              if (show(HomeFilterSection.rating))
                _Section(
                  title: l.homeFilterRating,
                  children: [
                    _choice(
                      l.homeAny,
                      f.minRating == null,
                      () => set(f.copyWith(minRating: () => null)),
                    ),
                    for (final r in kRatingOptions)
                      _choice(
                        l.homeRatingAtLeast(formatNumber(l, r)),
                        f.minRating == r,
                        () => set(f.copyWith(minRating: () => r)),
                      ),
                  ],
                ),
              if (show(HomeFilterSection.distance))
                _Section(
                  title: l.homeFilterDistance,
                  children: [
                    for (final km in {
                      ...kDistanceOptions,
                      f.maxDistanceKm,
                    }.toList()..sort())
                      _choice(
                        l.homeDistanceWithin(formatNumber(l, km)),
                        f.maxDistanceKm == km,
                        () => set(f.copyWith(maxDistanceKm: km)),
                      ),
                  ],
                ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (f.hasNarrowingFilters)
                    TextButton(
                      onPressed: controller.clearFilters,
                      child: Text(l.homeClearFilters),
                    ),
                  FilledButton(
                    key: const Key('home-filters-done'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(120, 48),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.homeDone),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.hint});
  final String title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              style: const TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}
