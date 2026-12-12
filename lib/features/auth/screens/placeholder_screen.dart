import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/models/enums.dart';
import '../../cart/cart_controller.dart';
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
          if (user?.role == UserRole.cook &&
              context.watch<AuthController>().session.vendor?.verificationStatus ==
                  VerificationStatus.verified)
            IconButton(
              key: const Key('my-dishes-button'),
              tooltip: l.myDishesTooltip,
              icon: const Icon(Icons.restaurant_menu),
              onPressed: () => context.pushNamed(AppRoutes.myDishes),
            ),
          IconButton(
            key: const Key('profile-button'),
            tooltip: l.profileTooltip,
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.pushNamed(AppRoutes.profile),
          ),
          IconButton(
            key: const Key('cart-button'),
            tooltip: l.cartTitle,
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () => context.pushNamed(AppRoutes.cart),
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
            if (kDebugMode &&
                user?.role == UserRole.customer &&
                context.watch<CartController>().initialCart != null) ...[
              const SizedBox(height: 24),
              const _LoadTestCartButton(),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadTestCartButton extends StatefulWidget {
  const _LoadTestCartButton();
  @override
  State<_LoadTestCartButton> createState() => _LoadTestCartButtonState();
}

class _LoadTestCartButtonState extends State<_LoadTestCartButton> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    return TextButton.icon(
      key: const Key('load-test-cart'),
      icon: const Icon(Icons.shopping_bag_outlined),
      label: Text(AppLocalizations.of(context).checkoutLoadTestCart),
      onPressed: _busy || cart.isLoading || cart.customerId == null
          ? null
          : () async {
              setState(() => _busy = true);
              final uid = cart.customerId;
              await cart.loadTestCart();
              if (!context.mounted) return;
              setState(() => _busy = false);
              if (uid == cart.customerId) context.pushNamed(AppRoutes.cart);
            },
    );
  }
}
