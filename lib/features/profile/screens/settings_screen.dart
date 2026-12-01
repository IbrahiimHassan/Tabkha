import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';

const kAppVersion = 'v1.0';

/// Settings: language, large-text mode and account options (IB-7).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthController>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.errorContainer,
          child: Icon(Icons.logout, color: AppColors.error),
        ),
        title: Text(l.logoutTitle),
        content: Text(l.logoutBody),
        actions: [
          TextButton(
            key: const Key('logout-cancel'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('logout-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(110, 48),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.logout),
          ),
        ],
      ),
    );
    if (ok == true) {
      // Leave settings first; the router guard then sends a signed-out user to login.
      await auth.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = context.watch<SettingsController>();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(l.settingsTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _Section(l.languageSection),
          _Card(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const Icon(Icons.translate, color: AppColors.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(child: Text(l.languageLabel, style: t.titleMedium)),
                _LanguageToggle(
                  isArabic: isArabic,
                  arabicLabel: l.languageArabic,
                  englishLabel: l.languageEnglish,
                  onChanged: (code) {
                    settings.setLanguage(code);
                    context.read<AuthController>().updateLanguage(code);
                  },
                ),
              ]),
            ),
          ]),
          _Section(l.appearanceSection),
          _Card(children: [
            SwitchListTile(
              key: const Key('large-text-switch'),
              secondary: const Icon(Icons.format_size, color: AppColors.onSurfaceVariant),
              title: Text(l.largeTextMode, style: t.titleMedium),
              subtitle: Text(l.largeTextSub),
              value: settings.isLarge,
              activeTrackColor: AppColors.primary,
              onChanged: settings.setLarge,
            ),
          ]),
          _Section(l.aboutSection),
          _Card(children: [
            ListTile(
              leading: const Icon(Icons.policy_outlined, color: AppColors.onSurfaceVariant),
              title: Text(l.termsPrivacy),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _info(context, l.termsPrivacy, l.termsComingSoon),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.onSurfaceVariant),
              title: Text(l.aboutTabkha),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _info(context, l.aboutTabkha, l.aboutBody),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.verified_outlined, color: AppColors.onSurfaceVariant),
              title: Text(l.versionLabel),
              trailing: const Text(kAppVersion, style: TextStyle(color: AppColors.onSurfaceVariant)),
            ),
          ]),
          const SizedBox(height: 24),
          Center(
            child: TextButton.icon(
              key: const Key('settings-logout'),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout),
              label: Text(l.logout),
            ),
          ),
        ],
      ),
    );
  }

  void _info(BuildContext context, String title, String body) {
    final l = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close))],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(label.toUpperCase(),
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(letterSpacing: 1, color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w700)),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({
    required this.isArabic,
    required this.arabicLabel,
    required this.englishLabel,
    required this.onChanged,
  });
  final bool isArabic;
  final String arabicLabel;
  final String englishLabel;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(String key, String label, bool selected, String code) => Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            key: Key(key),
            onTap: () => onChanged(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.onSurfaceVariant,
                  )),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('lang-ar', arabicLabel, isArabic, 'ar'),
        seg('lang-en', englishLabel, !isArabic, 'en'),
      ]),
    );
  }
}
