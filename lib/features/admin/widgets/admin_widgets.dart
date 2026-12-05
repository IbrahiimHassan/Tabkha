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
