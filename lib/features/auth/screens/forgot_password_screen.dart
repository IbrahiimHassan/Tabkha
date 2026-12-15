import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../auth_controller.dart';
import '../auth_repository.dart';
import '../registration_validator.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  String? _sentTo;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthController>();
    final email = _email.text.trim();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.sendPasswordReset(
        email,
        lang: Localizations.localeOf(context).languageCode,
      );
      if (mounted) setState(() => _sentTo = email);
    } on AuthException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.code == 'user-not-found'
              ? l.errNoAccountForEmail
              : authErrorMessage(l, e.code),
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
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.mark_email_unread_outlined,
                      size: 56,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l.forgotTitle,
                  textAlign: TextAlign.center,
                  style: t.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.forgotSubtitle,
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                FieldLabel(l.emailLabel),
                AppTextField(
                  controller: _email,
                  icon: Icons.mail_outline,
                  hint: l.emailHint,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.email(v)),
                ),
                const SizedBox(height: 16),
                LoadingButton(
                  label: l.sendResetLink,
                  icon: Icons.send_outlined,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                if (_error != null) MessageBanner(text: _error!),
                if (_sentTo != null)
                  MessageBanner(
                    isError: false,
                    title: l.linkSentTitle,
                    text: l.linkSentBody(_sentTo!),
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
                          Icons.support_agent,
                          size: 18,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l.needHelp, style: t.bodySmall)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextButton.icon(
                  onPressed: () => context.goNamed(AppRoutes.login),
                  icon: const Icon(Icons.arrow_back),
                  label: Text(l.backToLogin),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
