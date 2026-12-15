import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../onboarding_controller.dart';
import 'onboarding_page.dart';

/// Onboarding step 1: kitchen name and optional bio (IB-9). Next opens the
/// map where the cook pins the kitchen's location.
class OnboardingStep1Screen extends StatefulWidget {
  const OnboardingStep1Screen({super.key});

  @override
  State<OnboardingStep1Screen> createState() => _OnboardingStep1ScreenState();
}

class _OnboardingStep1ScreenState extends State<OnboardingStep1Screen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _bio;

  @override
  void initState() {
    super.initState();
    final c = context.read<OnboardingController>();
    _name = TextEditingController(text: c.kitchenName);
    _bio = TextEditingController(text: c.bio);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    context.read<OnboardingController>().setKitchen(
      name: _name.text,
      bio: _bio.text,
    );
    context.pushNamed(AppRoutes.onboardingLocation);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: OnboardingPage(
        step: 1,
        title: l.onboardingStep1Title,
        subtitle: l.onboardingStep1Sub,
        actions: [
          LoadingButton(
            key: const Key('onboarding-next'),
            label: l.onboardingNext,
            onPressed: _next,
          ),
        ],
        children: [
          FieldLabel(l.kitchenNameLabel),
          TextFormField(
            key: const Key('kitchen-name'),
            controller: _name,
            textInputAction: TextInputAction.next,
            validator: (v) => validationMessage(
              l,
              (v ?? '').trim().isEmpty ? 'kitchenNameRequired' : null,
            ),
            decoration: InputDecoration(
              hintText: l.kitchenNameHint,
              prefixIcon: Icon(
                Icons.soup_kitchen_outlined,
                color: AppColors.outline,
              ),
            ),
          ),
          FieldLabel(l.kitchenBioLabel),
          TextFormField(
            key: const Key('kitchen-bio'),
            controller: _bio,
            maxLines: 3,
            decoration: InputDecoration(hintText: l.kitchenBioHint),
          ),
        ],
      ),
    );
  }
}
