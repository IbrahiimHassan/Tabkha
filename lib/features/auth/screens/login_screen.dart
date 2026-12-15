import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/tabkha_logo.dart';
import '../auth_controller.dart';
import '../auth_repository.dart';
import '../registration_validator.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthController>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.login(_email.text, _password.text);
      // The router guard redirects to the right home once the session is set.
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(l, e.code));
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
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: TabkhaLogo(size: 72)),
                const SizedBox(height: 16),
                Text(
                  l.loginTitle,
                  textAlign: TextAlign.center,
                  style: t.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.loginSubtitle,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FieldLabel(l.emailLabel),
                AppTextField(
                  controller: _email,
                  icon: Icons.mail_outline,
                  hint: l.emailHint,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.email(v)),
                ),
                FieldLabel(l.passwordLabel),
                AppTextField(
                  controller: _password,
                  icon: Icons.lock_outline,
                  hint: l.passwordLabel,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  // Login only requires a value; strength is enforced at sign-up.
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l.passwordRequired : null,
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () =>
                        context.pushNamed(AppRoutes.forgotPassword),
                    child: Text(l.forgotPasswordLink),
                  ),
                ),
                if (_error != null) ...[
                  MessageBanner(text: _error!),
                  const SizedBox(height: 12),
                ],
                LoadingButton(
                  label: l.loginButton,
                  icon: Icons.arrow_forward,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.outlineVariant)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        l.or,
                        style: TextStyle(color: AppColors.outline),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.outlineVariant)),
                  ],
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(AppRoutes.register),
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(l.createNewAccount),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user, size: 18, color: AppColors.herb),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l.trustBadge,
                        style: t.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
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
