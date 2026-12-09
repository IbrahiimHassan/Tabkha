import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../cook_orders_controller.dart';

TextStyle orderButtonTextStyle(BuildContext context) =>
    Theme.of(context).textTheme.labelLarge!
        .copyWith(fontSize: 16, fontWeight: FontWeight.w700);

String orderMoney(BuildContext context, double amount) {
  final locale = Localizations.localeOf(context).languageCode;
  final number = NumberFormat(
    amount == amount.roundToDouble() ? '#,##0' : '#,##0.00',
    locale,
  ).format(amount);
  return '$number ${locale == 'ar' ? 'ج.م' : 'EGP'}';
}

String orderDate(BuildContext context, DateTime date) => DateFormat(
  'd MMM, h:mm a',
  Localizations.localeOf(context).languageCode,
).format(date.toLocal());

String orderReference(String id) =>
    id.length > 12 ? id.substring(id.length - 8) : id;

String orderStatusLabel(AppLocalizations l, OrderStatus status) =>
    switch (status) {
      OrderStatus.placed => l.cookOrderPlaced,
      OrderStatus.accepted => l.cookOrderAccepted,
      OrderStatus.preparing => l.cookOrderPreparing,
      OrderStatus.ready => l.cookOrderReady,
      OrderStatus.outForDelivery => l.cookOrderOutForDelivery,
      OrderStatus.pickedUp => l.cookOrderPickedUp,
      OrderStatus.delivered => l.cookOrderDelivered,
      OrderStatus.rated => l.cookOrderRated,
      OrderStatus.rejected => l.cookOrderRejected,
      OrderStatus.cancelled => l.cookOrderCancelled,
    };

String orderActionLabel(AppLocalizations l, CookOrderAction action) =>
    switch (action) {
      CookOrderAction.accept => l.cookOrderAccept,
      CookOrderAction.reject => l.cookOrderReject,
      CookOrderAction.prepare => l.cookOrderStartPreparing,
      CookOrderAction.ready => l.cookOrderMarkReady,
      CookOrderAction.dispatch => l.cookOrderDispatch,
      CookOrderAction.pickUp => l.cookOrderPickUp,
      CookOrderAction.deliver => l.cookOrderMarkDelivered,
    };

String orderFailureLabel(AppLocalizations l, CookOrderFailure error) =>
    switch (error) {
      CookOrderFailure.network => l.cookOrderNetworkError,
      CookOrderFailure.stale => l.cookOrderStaleError,
      CookOrderFailure.unauthenticated => l.cookOrderAuthError,
      CookOrderFailure.permission => l.cookOrderActionPermissionError,
      CookOrderFailure.missing => l.cookOrderMissing,
      CookOrderFailure.unknown => l.cookOrderUpdateError,
    };

class OrderPanel extends StatelessWidget {
  const OrderPanel({super.key, required this.child, this.color = Colors.white});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: AppColors.outlineVariant.withValues(alpha: 0.25),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.onSurface.withValues(alpha: 0.025),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final terminalError =
        status == OrderStatus.rejected || status == OrderStatus.cancelled;
    final waiting =
        status == OrderStatus.placed ||
        status == OrderStatus.preparing ||
        status == OrderStatus.accepted;
    final color = terminalError
        ? AppColors.error
        : waiting
        ? const Color(0xFF795000)
        : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: terminalError
            ? AppColors.errorContainer
            : waiting
            ? const Color(0xFFFFE6B8)
            : AppColors.mint.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        orderStatusLabel(l, status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class OrderFailureBanner extends StatelessWidget {
  const OrderFailureBanner({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Color(0xFF690005)),
                ),
              ),
            ],
          ),
          if (onRetry != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                style: TextButton.styleFrom(
                  textStyle: orderButtonTextStyle(context),
                ),
                onPressed: onRetry,
                child: Text(AppLocalizations.of(context).cookOrdersRetry),
              ),
            ),
        ],
      ),
    ),
  );
}

class OrderItems extends StatelessWidget {
  const OrderItems({super.key, required this.items});
  final List<OrderItem> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final item in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 32),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${item.quantity}×',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: Text(
                  item.name,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Text(
                  orderMoney(context, item.price * item.quantity),
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class OrderAmount extends StatelessWidget {
  const OrderAmount({
    super.key,
    required this.label,
    required this.amount,
    this.emphasized = false,
  });
  final String label;
  final double amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      runSpacing: 4,
      spacing: 16,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: emphasized ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        Text(
          orderMoney(context, amount),
          style: TextStyle(
            color: emphasized ? AppColors.primary : AppColors.onSurface,
            fontSize: emphasized ? 21 : 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class OrderFulfillment extends StatelessWidget {
  const OrderFulfillment({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            order.deliveryType == 'delivery'
                ? Icons.delivery_dining
                : Icons.shopping_bag_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              order.deliveryType == 'delivery'
                  ? l.cookOrderDelivery
                  : l.cookOrderPickup,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class CookOrderButtons extends StatelessWidget {
  const CookOrderButtons({super.key, required this.order});
  final Order order;

  Future<void> _act(BuildContext context, CookOrderAction action) async {
    final controller = context.read<CookOrdersController>();
    if (controller.isBusy(order.id)) return;
    if (action == CookOrderAction.reject) {
      final l = AppLocalizations.of(context);
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (sheetContext) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.cookOrderRejectTitle(orderReference(order.id)),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(l.cookOrderRejectBody),
              if (order.paymentMethod == 'card') ...[
                const SizedBox(height: 12),
                Text(l.cookOrderRejectCardNote),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('confirm-reject-order'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  textStyle: orderButtonTextStyle(context),
                ),
                onPressed: () => Navigator.pop(sheetContext, true),
                child: Text(l.cookOrderReject),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('keep-order'),
                style: TextButton.styleFrom(
                  textStyle: orderButtonTextStyle(context),
                ),
                onPressed: () => Navigator.pop(sheetContext, false),
                child: Text(l.cookOrderKeep),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    await controller.act(order, action);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = context.watch<CookOrdersController>();
    final actions = cookOrderActions(order);
    final busy = controller.isBusy(order.id);
    final error = controller.actionError(order.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) ...[
          OrderFailureBanner(
            key: ValueKey('order-action-error-${order.id}'),
            message: orderFailureLabel(l, error),
          ),
          const SizedBox(height: 12),
        ],
        if (busy)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              liveRegion: true,
              child: Text(l.cookOrderUpdating, textAlign: TextAlign.center),
            ),
          ),
        if (actions.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  MediaQuery.textScalerOf(context).scale(16) > 19 ||
                  constraints.maxWidth < 320;
              final buttons = [
                for (final action in actions)
                  SizedBox(
                    width: stacked
                        ? constraints.maxWidth
                        : actions.length == 1
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 10) / 2,
                    child: FilledButton.icon(
                      key: ValueKey('order-${order.id}-${action.name}'),
                      style: FilledButton.styleFrom(
                        textStyle: orderButtonTextStyle(context),
                        backgroundColor: action == CookOrderAction.reject
                            ? AppColors.errorContainer
                            : AppColors.primary,
                        foregroundColor: action == CookOrderAction.reject
                            ? AppColors.error
                            : Colors.white,
                        disabledBackgroundColor: AppColors.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                      onPressed:
                          busy ||
                              controller.loading ||
                              controller.streamError != null
                          ? null
                          : () => _act(context, action),
                      icon: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(switch (action) {
                              CookOrderAction.reject => Icons.close,
                              CookOrderAction.prepare =>
                                Icons.soup_kitchen_outlined,
                              CookOrderAction.ready =>
                                Icons.room_service_outlined,
                              CookOrderAction.dispatch => Icons.delivery_dining,
                              CookOrderAction.pickUp =>
                                Icons.shopping_bag_outlined,
                              _ => Icons.check_circle_outline,
                            }, size: 20),
                      label: Text(
                        orderActionLabel(l, action),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ];
              return Wrap(spacing: 10, runSpacing: 10, children: buttons);
            },
          ),
      ],
    );
  }
}

class CookOrdersNavigation extends StatelessWidget {
  const CookOrdersNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NavigationBar(
      selectedIndex: 0,
      backgroundColor: AppColors.background,
      indicatorColor: AppColors.mint,
      onDestinationSelected: (index) {
        if (index == 0) context.goNamed(AppRoutes.incomingOrders);
        if (index == 1) context.pushNamed(AppRoutes.myDishes);
        if (index == 2) context.pushNamed(AppRoutes.profile);
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.receipt_long_outlined),
          label: l.cookOrdersTitle,
        ),
        NavigationDestination(
          icon: const Icon(Icons.soup_kitchen_outlined),
          label: l.cookOrdersDishes,
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          label: l.profileTitle,
        ),
      ],
    );
  }
}
