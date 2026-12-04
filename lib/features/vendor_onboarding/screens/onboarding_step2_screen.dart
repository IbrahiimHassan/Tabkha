import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../onboarding_controller.dart';
import 'onboarding_page.dart';

/// Onboarding step 2: private ID photo (IB-9).
class OnboardingStep2Screen extends StatefulWidget {
  const OnboardingStep2Screen({super.key});

  @override
  State<OnboardingStep2Screen> createState() => _OnboardingStep2ScreenState();
}

class _OnboardingStep2ScreenState extends State<OnboardingStep2Screen> {
  bool _showError = false;

  Future<void> _choose() async {
    final c = context.read<OnboardingController>();
    final bytes = await pickPhoto(context);
    if (bytes != null) c.setIdPhoto(bytes);
  }

  void _next() {
    final c = context.read<OnboardingController>();
    if (!c.step2Valid) {
      setState(() => _showError = true);
      return;
    }
    context.pushNamed(AppRoutes.onboardingStep3);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = context.watch<OnboardingController>();
    final photo = c.idPhoto;

    return OnboardingPage(
      step: 2,
      title: l.onboardingStep2Title,
      subtitle: l.onboardingStep2Sub,
      onBack: () => context.pop(),
      actions: [
        FilledButton(
          key: const Key('onboarding-next'),
          onPressed: _next,
          child: Text(l.onboardingNext),
        ),
      ],
      children: [
        if (c.isResubmission)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l.resubmitPhotosNote,
              key: const Key('resubmit-note'),
              style: t.bodySmall?.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 16),
        AspectRatio(
          aspectRatio: 1.6,
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: _showError && photo == null
                    ? AppColors.error
                    : AppColors.outlineVariant,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? InkWell(
                    key: const Key('id-add'),
                    onTap: _choose,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.badge_outlined,
                          size: 48,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(l.photoTake, style: t.titleMedium),
                        Text(
                          l.photoChoose,
                          style: t.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : Image.memory(
                    photo,
                    key: const Key('id-preview'),
                    fit: BoxFit.cover,
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.lock_outline, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l.idPhotoPrivate,
                style: t.bodySmall?.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
        if (photo != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  key: const Key('id-replace'),
                  onPressed: _choose,
                  icon: const Icon(Icons.autorenew),
                  label: Text(l.photoReplace),
                ),
                TextButton.icon(
                  key: const Key('id-remove'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () =>
                      context.read<OnboardingController>().setIdPhoto(null),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l.photoRemove),
                ),
              ],
            ),
          ),
        if (_showError && photo == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l.idPhotoRequired,
              key: const Key('id-error'),
              style: t.bodySmall?.copyWith(color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
