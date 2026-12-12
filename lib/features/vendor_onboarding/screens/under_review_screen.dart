import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import 'status_page.dart';

/// Cook state: pending. Read-only explanation with a 3-step progress view.
class UnderReviewScreen extends StatelessWidget {
  const UnderReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StatusPage(
      icon: Icons.hourglass_top_rounded,
      iconColor: const Color(0xFF835400),
      iconBackground: const Color(0xFFFFEBCB),
      title: l.underReviewTitle,
      body: l.underReviewBody,
      children: [
        InfoCard(
          child: Column(
            children: [
              _Step(label: l.statusSubmitted, state: _StepState.done),
              _Step(label: l.statusInReview, state: _StepState.current),
              _Step(
                label: l.statusApproved,
                state: _StepState.todo,
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InfoCard(
          color: AppColors.surface,
          child: Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l.underReviewNote)),
            ],
          ),
        ),
      ],
    );
  }
}

enum _StepState { done, current, todo }

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.state, this.last = false});
  final String label;
  final _StepState state;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final done = state == _StepState.done;
    final current = state == _StepState.current;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? AppColors.primary
                : (current ? AppColors.saffronContainer : AppColors.surface),
          ),
          child: Icon(
            done
                ? Icons.check
                : (current ? Icons.more_horiz : Icons.circle_outlined),
            size: 16,
            color: done ? Colors.white : AppColors.onSurface,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: last ? 0 : 10),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                color: state == _StepState.todo
                    ? AppColors.outline
                    : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
