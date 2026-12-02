import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/enums.dart';
import '../../../core/router/app_routes.dart';
import '../auth_controller.dart';

/// Temporary landing page for routes whose features are built in later stories.
/// Shows who is signed in and offers log out (IB-3).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = context.watch<AuthController>().session.user;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            key: const Key('cart-button'),
            tooltip: l.logout,
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () => context.read<AuthController>().logout(),
          ),
          IconButton(
            key: const Key('open-settings'),
            tooltip: l.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.pushNamed(AppRoutes.settings),
          ),
          IconButton(
            key: const Key('logout-button'),
            tooltip: l.logout,
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthController>().logout(),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              user?.name ?? '',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (user?.role == UserRole.customer &&
                title == l.customerHomeTitle) ...[
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: FilledButton.icon(
                  key: const Key('open-cart'),
                  onPressed: () => context.pushNamed(AppRoutes.cart),
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: Text(l.cartTitle),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
