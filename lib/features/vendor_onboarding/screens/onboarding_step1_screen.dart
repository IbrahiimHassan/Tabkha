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

/// Onboarding step 1: kitchen name, optional bio and address (IB-9).
class OnboardingStep1Screen extends StatefulWidget {
  const OnboardingStep1Screen({super.key});

  @override
  State<OnboardingStep1Screen> createState() => _OnboardingStep1ScreenState();
}

class _OnboardingStep1ScreenState extends State<OnboardingStep1Screen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _address;
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = context.read<OnboardingController>();
    _name = TextEditingController(text: c.kitchenName);
    _bio = TextEditingController(text: c.bio);
    _address = TextEditingController(text: c.address);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_checking || !_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final c = context.read<OnboardingController>();
    final router = GoRouter.of(context);
    c.setKitchen(name: _name.text, bio: _bio.text, address: _address.text);
    setState(() {
      _checking = true;
      _error = null;
    });
    final result = await c.resolveAddress();
    if (!mounted) return;
    setState(() => _checking = false);
    switch (result) {
      case AddressLookup.found:
        router.pushNamed(AppRoutes.onboardingStep2);
      case AddressLookup.notFound:
        setState(() => _error = l.addressNotFound);
      case AddressLookup.failed:
        setState(() => _error = l.addressLookupFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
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
            loading: _checking,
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
              prefixIcon: const Icon(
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
          FieldLabel(l.kitchenAddressLabel),
          TextFormField(
            key: const Key('kitchen-address'),
            controller: _address,
            textInputAction: TextInputAction.done,
            validator: (v) => validationMessage(
              l,
              (v ?? '').trim().isEmpty ? 'addressRequired' : null,
            ),
            decoration: InputDecoration(
              hintText: l.kitchenAddressHint,
              prefixIcon: const Icon(
                Icons.location_on_outlined,
                color: AppColors.outline,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              l.kitchenAddressNote,
              style: t.bodySmall?.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            MessageBanner(text: _error!),
          ],
        ],
      ),
    );
  }
}
