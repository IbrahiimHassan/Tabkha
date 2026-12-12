import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../home_filter.dart';
import '../preferences_controller.dart';
import '../widgets/home_labels.dart';
import '../widgets/profile_widgets.dart' show ProfileCard, ProfileMessage;

/// AL-5 Dietary Preferences. Pops with `true` when saved.
class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  late final PreferencesController _prefs = PreferencesController(
    repository: context.read<PreferencesRepository>(),
    uid: context.read<AuthController>().session.user?.uid ?? '',
  )..load();

  @override
  void dispose() {
    _prefs.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _prefs.save();
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(ok ? l.prefsSaved : l.prefsSaveFailed)),
      );
    if (ok && context.canPop()) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _prefs,
      builder: (context, _) {
        final p = _prefs;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            toolbarHeight: 64,
            titleSpacing: 0,
            title: Text(
              l.prefsTitle,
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
          body: switch (p.status) {
            PrefsStatus.loading => Semantics(
              key: const Key('prefs-loading'),
              label: l.prefsLoading,
              liveRegion: true,
              child: const Center(child: CircularProgressIndicator()),
            ),
            PrefsStatus.error => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ProfileMessage(
                  key: const Key('prefs-error'),
                  error: true,
                  icon: Icons.warning_amber_rounded,
                  title: l.homeErrorTitle,
                  body: l.prefsLoadError,
                  action: OutlinedButton(
                    key: const Key('prefs-retry'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 48),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: p.load,
                    child: Text(l.homeRetry),
                  ),
                ),
              ),
            ),
            PrefsStatus.ready => _form(context, p),
          },
          bottomNavigationBar: p.status != PrefsStatus.ready
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    key: const Key('prefs-save'),
                    onPressed: p.saving ? null : _save,
                    icon: p.saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check),
                    label: Text(l.prefsSave),
                  ),
                ),
        );
      },
    );
  }

  Widget _form(BuildContext context, PreferencesController p) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget sectionTitle(
      IconData icon,
      Color color,
      String title,
      String badge, {
      Color? badgeColor,
    }) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            badge,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: badgeColor ?? AppColors.primary,
            ),
          ),
        ),
      ],
    );
    const muted = TextStyle(color: AppColors.onSurfaceVariant);
    final rangeMin = p.budgetMin ?? kPriceSliderMin;
    final rangeMax = p.budgetMax ?? kPriceSliderMax;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          key: const Key('prefs-list'),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
          children: [
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.tune, size: 14, color: AppColors.herb),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            l.prefsHeaderBadge,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.prefsHeaderTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(l.prefsHeaderBody, style: muted),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle(
                    Icons.favorite,
                    AppColors.primary,
                    l.prefsPreferTitle,
                    l.prefsSelected(p.preferredTags.length),
                  ),
                  const SizedBox(height: 4),
                  Text(l.prefsPreferBody, style: muted),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in kPreferredTagOptions)
                        FilterChip(
                          key: ValueKey('prefs-tag-$t'),
                          label: Text(dietLabel(l, t)),
                          selected: p.preferredTags.contains(t),
                          onSelected: (_) => p.togglePreferred(t),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle(
                    Icons.shield,
                    AppColors.error,
                    l.prefsAvoidTitle,
                    l.prefsFlagged(p.avoidAllergens.length),
                    badgeColor: AppColors.error,
                  ),
                  const SizedBox(height: 4),
                  Text(l.prefsAvoidBody, style: muted),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in kAllergenOptions)
                        FilterChip(
                          key: ValueKey('prefs-allergen-$a'),
                          label: Text(allergenLabel(l, a)),
                          selected: p.avoidAllergens.contains(a),
                          showCheckmark: false,
                          avatar: p.avoidAllergens.contains(a)
                              ? const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: AppColors.error,
                                )
                              : null,
                          selectedColor: AppColors.errorContainer,
                          labelStyle: TextStyle(
                            color: p.avoidAllergens.contains(a)
                                ? AppColors.error
                                : null,
                          ),
                          onSelected: (_) => p.toggleAllergen(a),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle(
                    Icons.payments_outlined,
                    AppColors.saffron,
                    l.prefsBudgetTitle,
                    priceRangeText(
                      l,
                      p.budgetMin,
                      p.budgetMax,
                      any: l.filtersPriceAny,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(l.prefsBudgetBody, style: muted),
                  RangeSlider(
                    key: const Key('prefs-budget-slider'),
                    min: kPriceSliderMin,
                    max: kPriceSliderMax,
                    divisions:
                        ((kPriceSliderMax - kPriceSliderMin) / kPriceSliderStep)
                            .round(),
                    values: RangeValues(rangeMin, rangeMax),
                    labels: RangeLabels(
                      formatNumber(l, rangeMin),
                      formatNumber(l, rangeMax),
                    ),
                    onChanged: (r) => p.setBudget(
                      r.start <= kPriceSliderMin ? null : r.start,
                      r.end >= kPriceSliderMax ? null : r.end,
                    ),
                  ),
                  _ends(
                    l.homePrice(formatNumber(l, kPriceSliderMin)),
                    l.filtersPriceMaxEnd(formatNumber(l, kPriceSliderMax)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle(
                    Icons.near_me,
                    AppColors.primary,
                    l.prefsDistanceTitle,
                    l.homeDistanceKm(formatNumber(l, p.maxDistanceKm)),
                  ),
                  const SizedBox(height: 4),
                  Text(l.prefsDistanceBody, style: muted),
                  Slider(
                    key: const Key('prefs-distance-slider'),
                    min: kDistanceSliderMin,
                    max: kDistanceSliderMax,
                    divisions: (kDistanceSliderMax - kDistanceSliderMin)
                        .round(),
                    value: p.maxDistanceKm,
                    label: l.homeDistanceKm(formatNumber(l, p.maxDistanceKm)),
                    onChanged: p.setDistance,
                  ),
                  _ends(
                    l.homeDistanceKm(formatNumber(l, kDistanceSliderMin)),
                    l.homeDistanceKm(formatNumber(l, kDistanceSliderMax)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ends(String start, String end) => Padding(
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
