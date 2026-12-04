import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import 'status_page.dart';

/// Cook state: rejected. Shows the admin's reason; the cook can edit and resubmit.
class RejectedScreen extends StatelessWidget {
  const RejectedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reason = context
        .watch<AuthController>()
        .session
        .vendor
        ?.rejectionReason;
    final hasReason = reason != null && reason.trim().isNotEmpty;
    return StatusPage(
      icon: Icons.assignment_late_outlined,
      iconColor: AppColors.error,
      iconBackground: AppColors.errorContainer,
      title: l.rejectedTitle,
      body: l.rejectedBody,
      children: [
        InfoCard(
          color: AppColors.errorContainer.withValues(alpha: 0.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.rejectionReasonLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hasReason ? reason : l.noReasonGiven,
                key: const Key('rejection-reason'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('edit-resubmit'),
          onPressed: () => context.goNamed(AppRoutes.onboardingStep1),
          icon: const Icon(Icons.edit_outlined),
          label: Text(l.editResubmit),
        ),
      ],
    );
  }
}
