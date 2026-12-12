import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../earnings/earnings_labels.dart';
import '../cook_orders_controller.dart';
import '../widgets/cook_order_widgets.dart';
import '../widgets/mock_order_tools.dart';
import 'incoming_orders_screen.dart';

/// Kitchen order summary and entry points for the cook's business tools.
class CookDashboardScreen extends StatelessWidget {
  const CookDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = context.watch<AuthController>().session.user?.name ?? '';
    final orders = context.watch<CookOrdersController>();
    final business = EarningsLabels(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.cookDashboardTitle),
        actions: [
          IconButton(
            key: const Key('my-dishes-button'),
            tooltip: l.myDishesTooltip,
            onPressed: () => context.pushNamed(AppRoutes.myDishes),
            icon: const Icon(Icons.restaurant_menu),
          ),
          IconButton(
            key: const Key('profile-button'),
            tooltip: l.profileTooltip,
            onPressed: () => context.pushNamed(AppRoutes.profile),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            key: const Key('open-settings'),
            tooltip: l.settingsTooltip,
            onPressed: () => context.pushNamed(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      bottomNavigationBar: const CookOrdersNavigation(dashboard: true),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l.cookOrdersGreeting(name),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              const CookKitchenHeading(),
              const MockOrderTools(),
              const SizedBox(height: 20),
              if (orders.loading)
                const Center(child: CircularProgressIndicator())
              else if (orders.streamError != null)
                OrderFailureBanner(
                  message: l.cookOrdersLoadError,
                  onRetry: orders.retry,
                )
              else if (orders.vendorId == null)
                OrderFailureBanner(message: l.cookOrderPermissionError)
              else ...[
                OrderPanel(
                  color: const Color(0xFFFFEBCB),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Icon(
                          Icons.notifications_active_outlined,
                          color: Color(0xFF795000),
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l.cookOrdersWaiting(
                          orders.ordersFor(CookOrderTab.newOrders).length,
                        ),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l.cookOrdersActiveCount(
                          orders.ordersFor(CookOrderTab.active).length,
                        ),
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          textStyle: orderButtonTextStyle(context),
                        ),
                        key: const Key('view-cook-orders'),
                        onPressed: () =>
                            context.pushNamed(AppRoutes.incomingOrders),
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: Text(l.cookOrdersViewOrders),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                key: const Key('view-earnings'),
                onPressed: () => context.pushNamed(AppRoutes.earnings),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: Text(business.title),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('view-premium-plan'),
                onPressed: () => context.pushNamed(AppRoutes.premiumPlan),
                icon: const Icon(Icons.workspace_premium_outlined),
                label: Text(business.premium),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('view-weekly-insight'),
                onPressed: () => context.pushNamed(AppRoutes.weeklyInsight),
                icon: const Icon(Icons.insights_outlined),
                label: Text(business.insight),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  textStyle: orderButtonTextStyle(context),
                ),
                onPressed: () => context.pushNamed(AppRoutes.snapCapture),
                icon: const Icon(Icons.add),
                label: Text(l.cookOrdersAddDish),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
