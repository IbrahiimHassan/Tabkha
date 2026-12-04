import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../onboarding_controller.dart';
import 'onboarding_page.dart';

/// Onboarding step 3: kitchen photos and hygiene pledge, then submit (IB-9).
/// After a successful submit the session listener moves the cook to the
/// "under review" screen.
class OnboardingStep3Screen extends StatefulWidget {
  const OnboardingStep3Screen({super.key});

  @override
  State<OnboardingStep3Screen> createState() => _OnboardingStep3ScreenState();
}

class _OnboardingStep3ScreenState extends State<OnboardingStep3Screen> {
  bool _showErrors = false;
  String? _error;

  Future<void> _add() async {
    final c = context.read<OnboardingController>();
    final l = AppLocalizations.of(context);
    if (c.kitchenPhotos.length >= kMaxKitchenPhotos) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.kitchenPhotosMax)));
      return;
    }
    final bytes = await pickPhoto(context);
    if (bytes != null) c.addKitchenPhoto(bytes);
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final c = context.read<OnboardingController>();
    setState(() {
      _showErrors = true;
      _error = null;
    });
    if (!c.step3Valid) return;
    try {
      await c.submit();
    } on OnboardingException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.key == 'alreadySubmitted'
              ? l.onboardingAlreadySubmitted
              : l.submitApplicationError,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.submitApplicationError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = context.watch<OnboardingController>();
    final noPhotos = _showErrors && c.kitchenPhotos.isEmpty;
    final noPledge = _showErrors && !c.hygienePledge;

    return OnboardingPage(
      step: 3,
      title: l.onboardingStep3Title,
      subtitle: l.onboardingStep3Sub,
      onBack: c.submitting ? null : () => context.pop(),
      actions: [
        LoadingButton(
          key: const Key('onboarding-submit'),
          label: l.submitApplication,
          loading: c.submitting,
          onPressed: _submit,
        ),
      ],
      children: [
        FieldLabel(l.kitchenPhotosLabel),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < c.kitchenPhotos.length; i++)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      c.kitchenPhotos[i],
                      key: Key('kitchen-photo-$i'),
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                  PositionedDirectional(
                    top: 2,
                    end: 2,
                    child: InkWell(
                      key: Key('kitchen-remove-$i'),
                      onTap: () => c.removeKitchenPhotoAt(i),
                      child: const CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.black54,
                        child: Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            if (c.kitchenPhotos.length < kMaxKitchenPhotos)
              InkWell(
                key: const Key('kitchen-add'),
                onTap: _add,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: noPhotos
                          ? AppColors.error
                          : AppColors.outlineVariant,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_a_photo_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.kitchenPhotoAdd,
                        style: t.labelSmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (noPhotos)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l.kitchenPhotosRequired,
              key: const Key('kitchen-photos-error'),
              style: t.bodySmall?.copyWith(color: AppColors.error),
            ),
          ),
        const SizedBox(height: 20),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: noPledge
                  ? AppColors.error
                  : AppColors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: CheckboxListTile(
            key: const Key('hygiene-pledge'),
            value: c.hygienePledge,
            onChanged: (v) => c.setHygienePledge(v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.primary,
            title: Text(l.hygienePledgeText, style: t.bodyMedium),
          ),
        ),
        if (noPledge)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l.hygienePledgeRequired,
              key: const Key('pledge-error'),
              style: t.bodySmall?.copyWith(color: AppColors.error),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          MessageBanner(text: _error!),
        ],
      ],
    );
  }
}
