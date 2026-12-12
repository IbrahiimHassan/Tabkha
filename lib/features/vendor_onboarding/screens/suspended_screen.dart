import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import 'status_page.dart';

/// Cook state: suspended. Strictly read-only: no edit or resubmit action.
class SuspendedScreen extends StatelessWidget {
  const SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StatusPage(
      icon: Icons.pause_circle_outline,
      iconColor: AppColors.onSurfaceVariant,
      iconBackground: AppColors.surface,
      badge: l.readOnlyBadge,
      title: l.suspendedTitle,
      body: l.suspendedBody,
      children: [
        InfoCard(
          color: AppColors.surface,
          child: Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.saffronContainer,
                child: Icon(
                  Icons.support_agent,
                  size: 18,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l.suspendedHelp)),
            ],
          ),
        ),
      ],
    );
  }
}
