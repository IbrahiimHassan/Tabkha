import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/models/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../auth_controller.dart';
import '../registration_service.dart';
import '../registration_validator.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  UserRole? _role = UserRole.customer;
  bool _terms = false;
  bool _loading = false;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  /// '+20' + the typed digits, without a leading 0 (e.g. 0101... -> +20101...).
  String get _fullPhone {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty
        ? ''
        : '+20${digits.replaceFirst(RegExp(r'^0+'), '')}';
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final valid = _form.currentState!.validate();
    if (!valid || RegistrationValidator.terms(_terms) != null || _role == null) {
      return;
    }

    final l = AppLocalizations.of(context);
    final auth = context.read<AuthController>();
    final language = Localizations.localeOf(context).languageCode == 'ar'
        ? 'ar'
        : 'en';
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.register(
        email: _email.text.trim(),
        password: _password.text,
        name: _name.text,
        phone: _fullPhone,
        role: _role,
        language: language,
      );
      // The router guard redirects to the right home once the session is set.
    } on RegistrationException catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(l, e.errors['form'] ?? 'unknown'),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.errGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.createAccountTitle,
                  style: t.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.createAccountSubtitle,
                  style: t.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.iWantTo,
                        style: t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(Icons.verified, size: 16, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      l.safeVerified,
                      style: t.labelSmall?.copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _RoleCard(
                          key: const Key('role-customer'),
                          icon: Icons.restaurant,
                          title: l.roleCustomerTitle,
                          subtitle: l.roleCustomerSub,
                          selected: _role == UserRole.customer,
                          onTap: () =>
                              setState(() => _role = UserRole.customer),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _RoleCard(
                          key: const Key('role-cook'),
                          icon: Icons.soup_kitchen_outlined,
                          title: l.roleCookTitle,
                          subtitle: l.roleCookSub,
                          selected: _role == UserRole.cook,
                          onTap: () => setState(() => _role = UserRole.cook),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l.roleCannotChange,
                        style: t.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                FieldLabel(l.fullName),
                AppTextField(
                  controller: _name,
                  icon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.name(v)),
                ),
                FieldLabel(l.emailLabel),
                AppTextField(
                  controller: _email,
                  icon: Icons.mail_outline,
                  hint: l.emailHint,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.email(v)),
                ),
                FieldLabel(l.phoneNumber),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'EG  +20',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppTextField(
                        controller: _phone,
                        icon: Icons.call_outlined,
                        hint: '101 234 5678',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.telephoneNumberNational,
                        ],
                        validator: (v) => validationMessage(
                          l,
                          RegistrationValidator.phone(_fullPhone),
                        ),
                      ),
                    ),
                  ],
                ),
                FieldLabel(l.passwordLabel),
                AppTextField(
                  controller: _password,
                  icon: Icons.lock_outline,
                  hint: l.passwordLabel,
                  obscure: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.password(v)),
                ),
                FieldLabel(l.confirmPassword),
                AppTextField(
                  controller: _confirm,
                  icon: Icons.lock_outline,
                  hint: l.confirmPassword,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => validationMessage(
                    l,
                    RegistrationValidator.confirmPassword(_password.text, v),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.saffronContainer,
                        child: Icon(
                          Icons.favorite_border,
                          size: 18,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.homeCookingTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(l.homeCookingSub, style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => setState(() => _terms = !_terms),
                  child: Row(
                    children: [
                      Checkbox(
                        key: const Key('terms-checkbox'),
                        value: _terms,
                        onChanged: (v) => setState(() => _terms = v ?? false),
                      ),
                      Expanded(child: Text(l.agreeTerms, style: t.bodyMedium)),
                    ],
                  ),
                ),
                if (_submitted && RegistrationValidator.terms(_terms) != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      l.termsRequired,
                      style: TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ),
                if (_error != null) ...[
                  MessageBanner(text: _error!),
                  const SizedBox(height: 12),
                ],
                LoadingButton(
                  label: l.createAccountButton,
                  icon: Icons.arrow_forward,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.alreadyHaveAccount),
                    TextButton(
                      onPressed: () => context.goNamed(AppRoutes.login),
                      child: Text(l.logIn),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.card : AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: selected
                        ? AppColors.mint
                        : AppColors.surface,
                    child: Icon(
                      icon,
                      color: selected
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (selected)
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.primary,
                      child: Icon(Icons.check, size: 16, color: Colors.white),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
