import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../orders/widgets/order_history_labels.dart';
import '../../orders/widgets/stitch_business_widgets.dart';

String roleLabel(AppLocalizations l, UserRole role) {
  switch (role) {
    case UserRole.customer:
      return l.profileRoleCustomer;
    case UserRole.cook:
      return l.profileRoleCook;
    case UserRole.admin:
      return l.profileRoleAdmin;
  }
}

/// First letters of the first two words of [name], for the avatar.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => String.fromCharCode(p.runes.first)).join().toUpperCase();
}

/// Profile overview (IB-8): who the user is, with links to edit and settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final auth = context.watch<AuthController>();
    final user = auth.session.user;
    if (user == null) return const Scaffold();
    final isVerifiedCook =
        user.role == UserRole.cook && auth.session.vendor?.verificationStatus == VerificationStatus.verified;

    return Scaffold(
      bottomNavigationBar: isVerifiedCook && auth.session.vendor?.isVerified == true
          ? const StitchBusinessNavigation(selected: AppRoutes.profile)
          : user.role == UserRole.customer
          ? const StitchBusinessNavigation(customer: true, selected: AppRoutes.profile)
          : null,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(l.profileTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Center(child: _Avatar(name: user.name)),
          const SizedBox(height: 16),
          Text(user.name,
              key: const Key('profile-name'),
              textAlign: TextAlign.center,
              style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (auth.email != null)
            Text(auth.email!,
                key: const Key('profile-email'),
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant)),
          Text(user.phone,
              key: const Key('profile-phone'),
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 12),
          Center(
            child: Container(
              key: const Key('profile-role'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(999)),
              child: Text(roleLabel(l, user.role),
                  style: t.labelLarge?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 24),
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              _MenuTile(
                key: const Key('profile-edit'),
                icon: Icons.manage_accounts_outlined,
                label: l.editProfileTitle,
                onTap: () => context.pushNamed(AppRoutes.editProfile),
              ),
              if (isVerifiedCook) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                _MenuTile(
                  key: const Key('profile-my-dishes'),
                  icon: Icons.restaurant_menu,
                  label: l.profileMyDishes,
                  onTap: () => context.pushNamed(AppRoutes.myDishes),
                ),
              ],
              if (user.role == UserRole.customer) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                _MenuTile(
                  key: const Key('profile-order-history'),
                  icon: Icons.receipt_long_outlined,
                  label: orderHistoryTitle(context),
                  onTap: () => context.pushNamed(AppRoutes.orderHistory),
                ),
              ],
              const Divider(height: 1, indent: 16, endIndent: 16),
              _MenuTile(
                key: const Key('profile-settings'),
                icon: Icons.settings_outlined,
                label: l.settingsTitle,
                onTap: () => context.pushNamed(AppRoutes.settings),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        key: const Key('profile-avatar'),
        radius: 52,
        backgroundColor: const Color(0xFFF7E8CF),
        child: Text(initialsOf(name),
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: AppColors.herb, fontWeight: FontWeight.w700)),
      );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: AppColors.surfaceLow,
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(label, style: Theme.of(context).textTheme.titleMedium),
        trailing: Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right),
        onTap: onTap,
      );
}
