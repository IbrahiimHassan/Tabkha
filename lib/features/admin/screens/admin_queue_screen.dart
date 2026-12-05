import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/users/user_repository.dart';
import '../../../core/vendors/vendor_repository.dart';
import '../../discovery/widgets/profile_widgets.dart' show ProfileMessage;
import '../../discovery/widgets/shared_widgets.dart';
import '../admin_queue_controller.dart';
import '../application_review_controller.dart' show ReviewOutcome;
import '../widgets/admin_widgets.dart';

/// AL-2 admin application queue: Pending / Approved / Rejected.
class AdminQueueScreen extends StatefulWidget {
  const AdminQueueScreen({super.key});

  @override
  State<AdminQueueScreen> createState() => _AdminQueueScreenState();
}

class _AdminQueueScreenState extends State<AdminQueueScreen> {
  late final AdminQueueController _queue = AdminQueueController(
    vendors: context.read<VendorRepository>(),
    users: context.read<UserRepository>(),
    dishes: context.read<DishRepository>(),
  )..start();
  final _search = TextEditingController();
  QueueTab _tab = QueueTab.pending;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _queue.setQuery(_search.text));
  }

  @override
  void dispose() {
    _search.dispose();
    _queue.dispose();
    super.dispose();
  }

  Future<void> _open(String vendorId) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await context.pushNamed<ReviewOutcome>(
      AppRoutes.adminApplicationReview,
      pathParameters: {'vendorId': vendorId},
    );
    if (outcome == null || !mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            outcome.approved
                ? l.adminApproved(outcome.kitchenName)
                : l.adminRejected(outcome.kitchenName),
          ),
        ),
      );
  }

  String _tabLabel(AppLocalizations l, QueueTab t) => switch (t) {
    QueueTab.pending => l.adminTabPending,
    QueueTab.approved => l.adminTabApproved,
    QueueTab.rejected => l.adminTabRejected,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _queue,
      builder: (context, _) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            key: const Key('admin-queue-list'),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
            children: [
              Semantics(
                header: true,
                child: Text(
                  l.adminQueueTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l.adminQueueSubtitle,
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('admin-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l.adminSearchHint,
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
                    for (final t in QueueTab.values)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: _TabPill(
                          key: Key('admin-tab-${t.name}'),
                          label: _tabLabel(l, t),
                          count: _queue.loading ? null : _queue.count(t),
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
    if (_queue.failed) {
      return [
        ProfileMessage(
          key: const Key('admin-error'),
          error: true,
          icon: Icons.warning_amber_rounded,
          title: l.homeErrorTitle,
          body: l.adminErrorBody,
          action: OutlinedButton(
            key: const Key('admin-retry'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(120, 48),
              backgroundColor: Colors.white,
            ),
            onPressed: _queue.retry,
            child: Text(l.homeRetry),
          ),
        ),
      ];
    }
    if (_queue.loading) {
      return [
        Semantics(
          key: const Key('admin-loading'),
          label: l.adminLoading,
          liveRegion: true,
          child: const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    final entries = _queue.entries(_tab);
    if (entries.isEmpty) {
      final searching =
          _queue.query.trim().isNotEmpty && _queue.count(_tab) > 0;
      return [
        ProfileMessage(
          key: Key('admin-empty-${_tab.name}'),
          icon: searching ? Icons.search_off : Icons.playlist_add_check,
          title: searching
              ? l.adminNoResults(_queue.query.trim())
              : switch (_tab) {
                  QueueTab.pending => l.adminEmptyPendingTitle,
                  QueueTab.approved => l.adminEmptyApproved,
                  QueueTab.rejected => l.adminEmptyRejected,
                },
          body: !searching && _tab == QueueTab.pending
              ? l.adminEmptyPendingBody
              : '',
          action: !searching && _tab == QueueTab.pending
              ? TextButton.icon(
                  key: const Key('admin-view-approved'),
                  icon: const Icon(Icons.storefront_outlined),
                  onPressed: () => setState(() => _tab = QueueTab.approved),
                  label: Text(l.adminViewApproved, textAlign: TextAlign.center),
                )
              : null,
        ),
      ];
    }
    return [
      for (final e in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ApplicationCard(
            key: ValueKey('admin-app-${e.vendor.uid}'),
            entry: e,
            onTap: () => _open(e.vendor.uid),
          ),
        ),
    ];
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? Colors.white24 : AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({super.key, required this.entry, required this.onTap});
  final ApplicationEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = entry.vendor;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final hasId = (v.idPhotoPath ?? '').trim().isNotEmpty;
    final details = [
      if (entry.dishCount != null) l.adminDishCount(entry.dishCount!),
      hasId ? l.adminIdUploaded : l.adminIdMissing,
    ].join(' • ');
    return Material(
      color: Colors.white,
      borderRadius: kCardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.soup_kitchen_outlined,
                      color: AppColors.herb,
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
                        const SizedBox(height: 2),
                        Text(
                          entry.applicant?.name ?? l.adminUnknownApplicant,
                          style: const TextStyle(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        if (v.address.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: AppColors.outline,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  v.address.trim(),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.onSurfaceVariant,
                                  ),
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            hasId
                                ? Icons.verified_user_outlined
                                : Icons.report_gmailerrorred_outlined,
                            size: 16,
                            color: AppColors.herb,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              details,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ExcludeSemantics(
                    child: Icon(
                      rtl ? Icons.chevron_left : Icons.chevron_right,
                      color: AppColors.outline,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
