import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/count_badge.dart';
import '../cook_orders_controller.dart';

/// How many orders are waiting for the cook to accept or reject.
int _newOrderCount(BuildContext context) {
  try {
    return context
        .watch<CookOrdersController>()
        .ordersFor(CookOrderTab.newOrders)
        .length;
  } on ProviderNotFoundException {
    return 0;
  }
}

/// Stitch navigation used by the new business screens only.
class StitchBusinessNavigation extends StatelessWidget {
  const StitchBusinessNavigation({
    super.key,
    this.customer = false,
    required this.selected,
  });
  final bool customer;
  final String selected;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final destinations = customer
        ? <(IconData, String, String)>[
            (
              Icons.home_outlined,
              ar ? 'الرئيسية' : 'Home',
              AppRoutes.customerHome,
            ),
            (
              Icons.receipt_long_outlined,
              ar ? 'الطلبات' : 'Orders',
              AppRoutes.orderHistory,
            ),
            (Icons.person_outline, ar ? 'حسابي' : 'Profile', AppRoutes.profile),
          ]
        : <(IconData, String, String)>[
            (
              Icons.receipt_long_outlined,
              ar ? 'الطلبات' : 'Orders',
              AppRoutes.incomingOrders,
            ),
            (
              Icons.restaurant_outlined,
              ar ? 'الأطباق' : 'Dishes',
              AppRoutes.myDishes,
            ),
            (
              Icons.account_balance_wallet_outlined,
              ar ? 'الأرباح' : 'Earnings',
              AppRoutes.earnings,
            ),
            (
              Icons.storefront_outlined,
              ar ? 'حسابي' : 'Profile',
              AppRoutes.profile,
            ),
          ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .025),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              for (final item in destinations)
                Expanded(
                  child: TextButton(
                    key: ValueKey('stitch-nav-${item.$3}'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 8,
                      ),
                      foregroundColor: selected == item.$3
                          ? AppColors.primary
                          : AppColors.onSurface,
                    ),
                    onPressed: selected == item.$3
                        ? () {}
                        : () => GoRouter.maybeOf(context)?.goNamed(item.$3),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        item.$3 == AppRoutes.incomingOrders && !customer
                            ? CountBadge(
                                count: _newOrderCount(context),
                                child: Icon(item.$1, size: 25),
                              )
                            : Icon(item.$1, size: 25),
                        const SizedBox(height: 4),
                        Text(
                          item.$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontFamily:
                                Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.fontFamily ??
                                'Roboto',
                            fontWeight: selected == item.$3
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class StitchBusinessHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const StitchBusinessHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.customer = false,
    this.icon = Icons.soup_kitchen_outlined,
    this.onBack,
    this.toolbarHeight = 72,
    this.titleSize = 20,
  });
  final String title;
  final String? subtitle;
  final bool customer;
  final IconData icon;
  final VoidCallback? onBack;
  final double toolbarHeight;
  final double titleSize;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: toolbarHeight,
      titleSpacing: 16,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          if (onBack != null) ...[
            IconButton(onPressed: onBack, icon: const BackButtonIcon()),
            const SizedBox(width: 4),
          ] else if (!customer) ...[
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primary,
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (customer)
                  Text(
                    'TABKHA · طبخة',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .4,
                    ),
                  ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        size: 14,
                        color: Color(0xFF835400),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: .3,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [],
    );
  }
}

class StitchSegmentedTabs<T> extends StatelessWidget {
  const StitchSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.whiteSelection = false,
  });
  final List<(T, Widget, Key)> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool whiteSelection;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(whiteSelection ? 12 : 40),
    ),
    child: Row(
      children: [
        for (final item in items)
          Expanded(
            child: Material(
              color: selected == item.$1
                  ? (whiteSelection ? AppColors.card : AppColors.primary)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(whiteSelection ? 9 : 40),
              child: InkWell(
                key: item.$3,
                borderRadius: BorderRadius.circular(whiteSelection ? 9 : 40),
                onTap: () => onSelected(item.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 13,
                  ),
                  child: DefaultTextStyle(
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: selected == item.$1
                          ? (whiteSelection ? AppColors.primary : Colors.white)
                          : AppColors.onSurface,
                      fontWeight: selected == item.$1
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    child: item.$2,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
