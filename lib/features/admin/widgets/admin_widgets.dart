import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';

/// Colored pill for a vendor's verification status.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});
  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (text, bg, fg) = switch (status) {
      VerificationStatus.pending => (
        l.adminStatusPending,
        const Color(0xFFFFE6C2),
        const Color(0xFF7A4B00),
      ),
      VerificationStatus.verified => (
        l.adminStatusVerified,
        AppColors.mint,
        AppColors.primary,
      ),
      VerificationStatus.rejected => (
        l.adminStatusRejected,
        AppColors.errorContainer,
        AppColors.error,
      ),
      VerificationStatus.suspended => (
        l.adminStatusSuspended,
        AppColors.surface,
        AppColors.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon in a tinted rounded square plus a bold title: section headers.
class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 20, color: AppColors.herb),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Rounded tab with an optional count, used by the admin lists.
class AdminTabPill extends StatelessWidget {
  const AdminTabPill({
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
        color: selected ? AppColors.primary : AppColors.card,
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

/// Confirmation dialog for admin decisions. Returns true on confirm.
Future<bool> confirmAdminAction(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  required bool destructive,
}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          key: const Key('admin-confirm-cancel'),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.adminCancel),
        ),
        FilledButton(
          key: const Key('admin-confirm'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(100, 44),
            backgroundColor: destructive ? AppColors.error : AppColors.primary,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}
