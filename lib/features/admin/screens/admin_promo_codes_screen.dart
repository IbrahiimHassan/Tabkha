import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/promo_codes/promo_code_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../discovery/widgets/profile_widgets.dart' show ProfileMessage;
import '../../discovery/widgets/shared_widgets.dart';
import '../admin_promo_codes_controller.dart';
import '../promo_code_form.dart';
import '../widgets/admin_widgets.dart';

/// AL-9 admin promo codes: list, create, edit, activate / deactivate.
/// promoCodes belongs to Islam; usedCount is only written by checkout.
class AdminPromoCodesScreen extends StatefulWidget {
  const AdminPromoCodesScreen({super.key});

  @override
  State<AdminPromoCodesScreen> createState() => _AdminPromoCodesScreenState();
}

class _AdminPromoCodesScreenState extends State<AdminPromoCodesScreen> {
  late final AdminPromoCodesController _promos = AdminPromoCodesController(
    promos: context.read<PromoCodeRepository>(),
  )..start();
  final _search = TextEditingController();
  PromoFilter _filter = PromoFilter.all;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _promos.setQuery(_search.text));
  }

  @override
  void dispose() {
    _search.dispose();
    _promos.dispose();
    super.dispose();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openSheet([PromoCode? editing]) async {
    final l = AppLocalizations.of(context);
    final saved = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => PromoCodeSheet(controller: _promos, editing: editing),
    );
    if (saved == null) return;
    _snack(
      editing == null ? l.adminPromoCreated(saved) : l.adminPromoSaved(saved),
    );
  }

  Future<void> _toggle(PromoCode p, bool on) async {
    final l = AppLocalizations.of(context);
    final r = await _promos.setActive(p.code, on);
    if (r == PromoSaveResult.saved) {
      _snack(
        on ? l.adminPromoActivated(p.code) : l.adminPromoDeactivated(p.code),
      );
    } else {
      _snack(l.adminActionFailed);
    }
  }

  String _filterLabel(AppLocalizations l, PromoFilter f) => switch (f) {
    PromoFilter.all => l.adminTabAll,
    PromoFilter.active => l.adminPromoFilterActive,
    PromoFilter.inactive => l.adminPromoFilterInactive,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _promos,
      builder: (context, _) {
        final ready = !_promos.loading && !_promos.failed;
        final summary = _promos.summary;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              key: const Key('admin-promo-list'),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              l.adminNavPromoCodes,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l.adminPromoSubtitle,
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filled(
                      key: const Key('promo-create'),
                      tooltip: l.adminPromoCreateTooltip,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(56, 56),
                      ),
                      onPressed: ready ? () => _openSheet() : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (ready) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          key: const Key('promo-summary-live'),
                          title: l.adminPromoLive,
                          icon: Icons.circle,
                          iconColor: AppColors.herb,
                          value: '${summary.live}',
                          suffix: l.adminPromoOfTotal(summary.total),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryCard(
                          key: const Key('promo-summary-redeemed'),
                          title: l.adminPromoRedeemed,
                          icon: Icons.confirmation_number_outlined,
                          iconColor: AppColors.saffron,
                          value: '${summary.redeemed}',
                          suffix: l.adminPromoOrders,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('promo-search'),
                    controller: _search,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l.adminPromoSearchHint,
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
                        for (final f in PromoFilter.values)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: AdminTabPill(
                              key: Key('promo-filter-${f.name}'),
                              label: _filterLabel(l, f),
                              count: _promos.count(f),
                              selected: _filter == f,
                              onTap: () => setState(() => _filter = f),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                ..._content(context),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _content(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_promos.failed) {
      return [
        ProfileMessage(
          key: const Key('promo-error'),
          error: true,
          icon: Icons.warning_amber_rounded,
          title: l.homeErrorTitle,
          body: l.adminPromoError,
          action: OutlinedButton(
            key: const Key('promo-retry'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(120, 48),
              backgroundColor: Colors.white,
            ),
            onPressed: _promos.start,
            child: Text(l.homeRetry),
          ),
        ),
      ];
    }
    if (_promos.loading) {
      return [
        Semantics(
          key: const Key('promo-loading'),
          label: l.adminPromoLoading,
          liveRegion: true,
          child: const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    if (_promos.all.isEmpty) {
      return [
        ProfileMessage(
          key: const Key('promo-empty'),
          icon: Icons.confirmation_number_outlined,
          title: l.adminPromoEmptyTitle,
          body: l.adminPromoEmptyBody,
          action: FilledButton.icon(
            key: const Key('promo-empty-create'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(180, 48),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primary,
            ),
            onPressed: () => _openSheet(),
            icon: const Icon(Icons.add),
            label: Text(l.adminPromoCreateVoucher),
          ),
        ),
      ];
    }
    final entries = _promos.entries(_filter);
    if (entries.isEmpty) {
      final searching = _promos.query.trim().isNotEmpty;
      return [
        ProfileMessage(
          key: const Key('promo-no-results'),
          icon: searching ? Icons.search_off : Icons.filter_list_off,
          title: searching
              ? l.adminPromoNoResults(normalizePromoCode(_promos.query))
              : l.adminPromoEmptyFilter,
          body: '',
        ),
      ];
    }
    return [
      for (final p in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _PromoCard(
            key: ValueKey('promo-${p.code}'),
            promo: p,
            busy: _promos.toggling != null,
            onEdit: () => _openSheet(p),
            onToggle: (on) => _toggle(p, on),
          ),
        ),
    ];
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    super.key,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.suffix,
  });
  final String title;
  final IconData icon;
  final Color iconColor;
  final String value;
  final String suffix;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: kCardRadius,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(icon, size: 14, color: iconColor),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                suffix,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _PromoPill extends StatelessWidget {
  const _PromoPill({required this.text, required this.bg, required this.fg});
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
    ),
  );
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    super.key,
    required this.promo,
    required this.busy,
    required this.onEdit,
    required this.onToggle,
  });
  final PromoCode promo;
  final bool busy;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = promo;
    final exhausted = isExhausted(p);
    final left = (p.maxUses - p.usedCount).clamp(0, p.maxUses);
    final pct = redeemedPercent(p);
    final pill = exhausted
        ? _PromoPill(
            text: l.adminPromoExhausted,
            bg: AppColors.errorContainer,
            fg: AppColors.error,
          )
        : p.active
        ? _PromoPill(
            text: l.adminPromoActive,
            bg: AppColors.mint,
            fg: AppColors.primary,
          )
        : _PromoPill(
            text: l.adminPromoInactive,
            bg: AppColors.surface,
            fg: AppColors.onSurfaceVariant,
          );
    return Opacity(
      opacity: exhausted || !p.active ? 0.85 : 1,
      child: Material(
        color: exhausted || !p.active ? AppColors.surfaceLow : Colors.white,
        borderRadius: kCardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('promo-edit-${p.code}'),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              p.code,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          pill,
                        ],
                      ),
                    ),
                    Switch(
                      key: ValueKey('promo-toggle-${p.code}'),
                      value: p.active && !exhausted,
                      activeTrackColor: AppColors.primary,
                      onChanged: exhausted || busy ? null : onToggle,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  l.adminPromoPercentOff(p.percent),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      l.adminPromoUsesLeft(left, p.maxUses),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: exhausted
                            ? AppColors.error
                            : AppColors.onSurface,
                      ),
                    ),
                    Text(
                      l.adminPromoRedeemedPct(pct),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.herb,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    minHeight: 8,
                    backgroundColor: AppColors.surface,
                    color: exhausted ? AppColors.outline : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l.adminPromoEdit(p.code)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Create (code, percent, max uses) or edit (percent, max uses) a promo code.
/// Pops with the code when saved.
class PromoCodeSheet extends StatefulWidget {
  const PromoCodeSheet({super.key, required this.controller, this.editing});
  final AdminPromoCodesController controller;
  final PromoCode? editing;

  @override
  State<PromoCodeSheet> createState() => _PromoCodeSheetState();
}

class _PromoCodeSheetState extends State<PromoCodeSheet> {
  late final _code = TextEditingController(text: widget.editing?.code ?? '');
  late final _percent = TextEditingController(
    text: widget.editing?.percent.toString() ?? '',
  );
  late final _maxUses = TextEditingController(
    text: widget.editing?.maxUses.toString() ?? '',
  );
  PromoFieldError? _codeError;
  PromoFieldError? _percentError;
  PromoFieldError? _maxUsesError;
  bool _failed = false;
  bool _saving = false;

  bool get _editing => widget.editing != null;

  @override
  void dispose() {
    _code.dispose();
    _percent.dispose();
    _maxUses.dispose();
    super.dispose();
  }

  String? _text(AppLocalizations l, PromoFieldError? e) => switch (e) {
    null => null,
    PromoFieldError.codeRequired => l.adminPromoErrCodeRequired,
    PromoFieldError.codeFormat => l.adminPromoErrCodeFormat,
    PromoFieldError.codeTaken => l.adminPromoErrCodeTaken,
    PromoFieldError.percent => l.adminPromoErrPercent,
    PromoFieldError.maxUses => l.adminPromoErrMaxUses,
    PromoFieldError.belowUsed => l.adminPromoErrBelowUsed(
      widget.editing?.usedCount ?? 0,
    ),
  };

  Future<void> _submit() async {
    final used = widget.editing?.usedCount ?? 0;
    setState(() {
      _failed = false;
      _codeError = _editing ? null : validatePromoCode(_code.text);
      _percentError = validatePercent(_percent.text);
      _maxUsesError = validateMaxUses(_maxUses.text, usedCount: used);
    });
    if (_codeError != null || _percentError != null || _maxUsesError != null) {
      return;
    }
    setState(() => _saving = true);
    final percent = parsePromoNumber(_percent.text);
    final maxUses = parsePromoNumber(_maxUses.text);
    final code = _editing
        ? widget.editing!.code
        : normalizePromoCode(_code.text);
    final result = _editing
        ? await widget.controller.edit(code, percent: percent, maxUses: maxUses)
        : await widget.controller.create(
            code: code,
            percent: percent,
            maxUses: maxUses,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case PromoSaveResult.saved:
        Navigator.of(context).pop(code);
      case PromoSaveResult.codeTaken:
        setState(() => _codeError = PromoFieldError.codeTaken);
      case PromoSaveResult.belowUsed:
        setState(() => _maxUsesError = PromoFieldError.belowUsed);
      case PromoSaveResult.notFound:
      case PromoSaveResult.failed:
        setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    InputDecoration deco(IconData icon, String hint, PromoFieldError? error) =>
        InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.outline),
          errorText: _text(l, error),
          errorMaxLines: 3,
          fillColor: AppColors.surfaceLow,
        );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20 + inset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          _editing
                              ? l.adminPromoEdit(widget.editing!.code)
                              : l.adminPromoCreateTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        _editing
                            ? l.adminPromoEditSubtitle
                            : l.adminPromoCreateSubtitle,
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const CircleAvatar(
                  backgroundColor: AppColors.surface,
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: AppColors.herb,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              l.adminPromoCodeLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('promo-field-code'),
              controller: _code,
              readOnly: _editing,
              enabled: !_saving,
              textCapitalization: TextCapitalization.characters,
              textDirection: TextDirection.ltr,
              maxLength: kPromoCodeMaxLength,
              decoration: deco(
                Icons.sell_outlined,
                l.adminPromoCodeHint,
                _codeError,
              ),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: _editing ? AppColors.outline : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l.adminPromoPercentLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('promo-field-percent'),
              controller: _percent,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: deco(
                Icons.percent,
                l.adminPromoPercentHint,
                _percentError,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l.adminPromoMaxUsesLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('promo-field-max'),
              controller: _maxUses,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: deco(
                Icons.group_outlined,
                l.adminPromoMaxUsesHint,
                _maxUsesError,
              ),
            ),
            if (_editing) ...[
              const SizedBox(height: 6),
              Text(
                l.adminPromoUsedSoFar(widget.editing!.usedCount),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
            if (_failed) ...[
              const SizedBox(height: 12),
              Text(
                l.adminActionFailed,
                key: const Key('promo-sheet-failed'),
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('promo-submit'),
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _editing ? Icons.save_outlined : Icons.add_circle_outline,
                    ),
              label: Text(
                _editing ? l.adminPromoSave : l.adminPromoCreateButton,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('promo-cancel'),
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: Text(l.adminCancel),
            ),
          ],
        ),
      ),
    );
  }
}
