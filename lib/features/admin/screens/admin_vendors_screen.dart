import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendor_stats/vendor_stats_repository.dart';
import '../../../core/vendors/vendor_repository.dart';
import '../../discovery/kitchen_hours.dart';
import '../../discovery/widgets/home_labels.dart' show formatNumber;
import '../../discovery/widgets/profile_widgets.dart' show ProfileMessage;
import '../../discovery/widgets/shared_widgets.dart';
import '../admin_vendors_controller.dart';
import '../verification_writer.dart';
import '../widgets/admin_widgets.dart';

/// AL-3 admin vendors list: suspend or reinstate kitchens.
class AdminVendorsScreen extends StatefulWidget {
  const AdminVendorsScreen({super.key});

  @override
  State<AdminVendorsScreen> createState() => _AdminVendorsScreenState();
}

class _AdminVendorsScreenState extends State<AdminVendorsScreen> {
  late final AdminVendorsController _list = AdminVendorsController(
    vendors: context.read<VendorRepository>(),
    stats: context.read<VendorStatsRepository>(),
    writer: context.read<VerificationWriter>(),
  )..start();
  final _search = TextEditingController();
  VendorsTab _tab = VendorsTab.all;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _list.setQuery(_search.text));
  }

  @override
  void dispose() {
    _search.dispose();
    _list.dispose();
    super.dispose();
  }

  Future<void> _suspend(Vendor v) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmAdminAction(
      context,
      title: l.adminSuspendConfirmTitle(v.kitchenName),
      body: l.adminSuspendConfirmBody,
      action: l.adminSuspend,
      destructive: true,
    )) {
      return;
    }
    final ok = await _list.suspend(v);
    _show(
      messenger,
      ok ? l.adminSuspended(v.kitchenName) : l.adminActionFailed,
    );
  }

  Future<void> _reinstate(Vendor v) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmAdminAction(
      context,
      title: l.adminReinstateConfirmTitle(v.kitchenName),
      body: l.adminReinstateConfirmBody,
      action: l.adminReinstate,
      destructive: false,
    )) {
      return;
    }
    final ok = await _list.reinstate(v);
    _show(
      messenger,
      ok ? l.adminReinstated(v.kitchenName) : l.adminActionFailed,
    );
  }

  void _show(ScaffoldMessengerState messenger, String text) {
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String _tabLabel(AppLocalizations l, VendorsTab t) => switch (t) {
    VendorsTab.all => l.adminTabAll,
    VendorsTab.verified => l.adminTabVerified,
    VendorsTab.suspended => l.adminTabSuspended,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _list,
      builder: (context, _) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            key: const Key('admin-vendors-list'),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l.adminVendorsTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (!_list.loading && !_list.failed)
                    InfoPill(
                      key: const Key('admin-active-cooks'),
                      text: l.adminActiveCooks(
                        _list.count(VendorsTab.verified),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                l.adminVendorsSubtitle,
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('admin-vendors-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l.adminVendorsSearchHint,
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.outline,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final t in VendorsTab.values)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: AdminTabPill(
                          key: Key('admin-vendors-tab-${t.name}'),
                          label: _tabLabel(l, t),
                          count: _list.loading ? null : _list.count(t),
                          selected: _tab == t,
                          onTap: () => setState(() => _tab = t),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ..._content(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_list.failed) {
      return [
        ProfileMessage(
          key: const Key('admin-vendors-error'),
          error: true,
          icon: Icons.warning_amber_rounded,
          title: l.homeErrorTitle,
          body: l.adminVendorsError,
          action: OutlinedButton(
            key: const Key('admin-vendors-retry'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(120, 48),
              backgroundColor: Colors.white,
            ),
            onPressed: _list.retry,
            child: Text(l.homeRetry),
          ),
        ),
      ];
    }
    if (_list.loading) {
      return [
        Semantics(
          key: const Key('admin-vendors-loading'),
          label: l.adminVendorsLoading,
          liveRegion: true,
          child: const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    final entries = _list.entries(_tab);
    if (entries.isEmpty) {
      final searching = _list.query.trim().isNotEmpty && _list.count(_tab) > 0;
      return [
        ProfileMessage(
          key: Key('admin-vendors-empty-${_tab.name}'),
          icon: searching ? Icons.search_off : Icons.storefront_outlined,
          title: searching
              ? l.adminVendorsNoResults(_list.query.trim())
              : switch (_tab) {
                  VendorsTab.all => l.adminVendorsEmptyAll,
                  VendorsTab.verified => l.adminVendorsEmptyVerified,
                  VendorsTab.suspended => l.adminVendorsEmptySuspended,
                },
          body: '',
        ),
      ];
    }
    return [
      for (final e in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _VendorCard(
            key: ValueKey('admin-vendor-${e.vendor.uid}'),
            entry: e,
            expanded: _list.expanded == e.vendor.uid,
            saving: _list.saving == e.vendor.uid,
            onToggle: () => _list.toggle(e.vendor.uid),
            onSuspend: () => _suspend(e.vendor),
            onReinstate: () => _reinstate(e.vendor),
          ),
        ),
    ];
  }
}

class _VendorCard extends StatelessWidget {
  const _VendorCard({
    super.key,
    required this.entry,
    required this.expanded,
    required this.saving,
    required this.onToggle,
    required this.onSuspend,
    required this.onReinstate,
  });
  final VendorEntry entry;
  final bool expanded;
  final bool saving;
  final VoidCallback onToggle;
  final VoidCallback onSuspend;
  final VoidCallback onReinstate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = entry.vendor;
    final s = entry.stats;
    final rated = s != null && s.ratingCount > 0;
    final suspended = v.verificationStatus == VerificationStatus.suspended;
    final photo = v.kitchenPhotoUrls.isEmpty ? null : v.kitchenPhotoUrls.first;
    final ratingText = rated
        ? '${formatNumber(l, s.ratingAvg)} (${l.cookReviewsCount(s.ratingCount)})'
        : l.homeNewCook;

    return Material(
      color: Colors.white,
      borderRadius: kCardRadius,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: expanded
                ? l.adminHideDetails(v.kitchenName)
                : l.adminShowDetails(v.kitchenName),
            child: InkWell(
              key: ValueKey('admin-vendor-toggle-${v.uid}'),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: PhotoThumb(
                                url: photo,
                                width: 64,
                                height: 64,
                              ),
                            ),
                            PositionedDirectional(
                              end: 2,
                              bottom: 2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: suspended
                                      ? AppColors.error
                                      : AppColors.herb,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                v.kitchenName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              StatusPill(status: v.verificationStatus),
                            ],
                          ),
                          if (v.address.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              v.address.trim(),
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                  color: AppColors.saffron,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    ratingText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    ExcludeSemantics(
                      child: Icon(
                        expanded ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            _details(
              context,
              v,
              rated ? formatNumber(l, s.ratingAvg) : l.homeNewCook,
              suspended,
            ),
        ],
      ),
    );
  }

  Widget _details(
    BuildContext context,
    Vendor v,
    String rating,
    bool suspended,
  ) {
    final l = AppLocalizations.of(context);
    final cutoff = KitchenHours.parse(v.cutoffTime);
    final cutoffText = cutoff == null
        ? v.cutoffTime
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay(hour: cutoff.hour, minute: cutoff.minute),
          );
    Widget tile(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ],
        ),
      ),
    );
    return Container(
      key: ValueKey('admin-vendor-details-${v.uid}'),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1),
          const SizedBox(height: 12),
          SelectableText(
            l.adminCookId(v.uid),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tile(l.adminRating, rating),
              const SizedBox(width: 8),
              tile(l.adminCapacity, formatNumber(l, v.dailyCapacity)),
              const SizedBox(width: 8),
              tile(l.adminCutoff, cutoffText),
            ],
          ),
          const SizedBox(height: 16),
          if (entry.canSuspend)
            FilledButton.icon(
              key: ValueKey('admin-suspend-${v.uid}'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                backgroundColor: AppColors.errorContainer,
                foregroundColor: AppColors.error,
              ),
              onPressed: saving ? null : onSuspend,
              icon: const Icon(Icons.block),
              label: Text(l.adminSuspend),
            )
          else if (entry.canReinstate)
            FilledButton.icon(
              key: ValueKey('admin-reinstate-${v.uid}'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: saving ? null : onReinstate,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(l.adminReinstate),
            ),
        ],
      ),
    );
  }
}
