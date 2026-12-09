import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/orders/order_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../reviews/widgets/rate_order_entry.dart'; // AL-8 (Aly)
import '../order_tracking_controller.dart';
import '../widgets/cook_order_widgets.dart'
    show
        OrderPanel,
        OrderFailureBanner,
        orderButtonTextStyle,
        orderDate,
        orderReference,
        orderMoney;
import '../widgets/order_tracking_widgets.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().session.user;
    if (user == null || user.role != UserRole.customer) {
      return TrackingScaffold(child: TrackingUnavailable());
    }
    return ChangeNotifierProvider(
      key: ValueKey('tracking-${user.uid}-$orderId'),
      create: (context) => OrderTrackingController(
        repository: context.read<OrderRepository>(),
        orderId: orderId,
        customerId: user.uid,
      )..start(),
      child: const _TrackingView(),
    );
  }
}

class _TrackingView extends StatelessWidget {
  const _TrackingView();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = context.watch<OrderTrackingController>();
    final order = controller.order;
    if (controller.loading && order == null) {
      return const TrackingScaffold(
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (order == null) {
      return TrackingScaffold(
        child: TrackingUnavailable(
          message:
              controller.loadError != null &&
                  controller.loadError != TrackingFailure.unavailable
              ? l.trackingLoadError
              : null,
          onRetry: controller.loadError == TrackingFailure.unavailable
              ? null
              : controller.start,
        ),
      );
    }
    final large = MediaQuery.textScalerOf(context).scale(16) >= 20;
    final finished = isTrackingFinished(order.status);
    final itemCount = order.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return TrackingScaffold(
      order: order,
      child: ListView(
        key: const Key('tracking-list'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          if (controller.loading) const LinearProgressIndicator(),
          if (controller.loadError != null) ...[
            OrderFailureBanner(
              message: l.trackingLoadError,
              onRetry: controller.start,
            ),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.trackingUpdates,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(Icons.sync, size: 15, color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (large) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l.trackingLargeText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TrackingKitchenHeader(
            key: ValueKey(order.vendorId),
            vendorId: order.vendorId,
          ),
          const SizedBox(height: 16),
          if (finished) ...[
            Semantics(
              liveRegion: true,
              child: TrackingStatusPanel(order: order),
            ),
            const SizedBox(height: 16),
            RateOrderEntry(order: order),
          ],
          Semantics(liveRegion: true, child: TrackingTimeline(order: order)),
          const SizedBox(height: 16),
          TrackingPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.trackingDetails,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            '${item.quantity}× ${item.name}',
                            style: const TextStyle(fontSize: 13, height: 1.6),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: Text(
                            orderMoney(context, item.price * item.quantity),
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  order.deliveryType == 'delivery'
                      ? l.trackingDelivery
                      : l.trackingPickup,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                if (order.promoCode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l.cookOrderPromo(order.promoCode!),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              orderMoney(context, order.total),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  order.paymentMethod == 'card'
                                      ? Icons.credit_card
                                      : Icons.payments_outlined,
                                  size: 14,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    order.paymentMethod == 'card'
                                        ? l.trackingPaidOnline
                                        : l.trackingCash,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            ar ? '$itemCount أصناف' : '$itemCount items',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (controller.cancelError != null) ...[
                  const SizedBox(height: 12),
                  OrderFailureBanner(
                    key: const Key('tracking-cancel-error'),
                    message: trackingErrorLabel(l, controller.cancelError!),
                  ),
                ],
                if (controller.canCancel || controller.isCancelling) ...[
                  const SizedBox(height: 18),
                  _CancelOrder(order: order),
                ],
                if (!finished) ...[
                  const SizedBox(height: 10),
                  Text(
                    l.trackingCancelHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  orderDate(context, order.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
          if (finished) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              key: const Key('tracking-find-cooks'),
              style: OutlinedButton.styleFrom(
                textStyle: orderButtonTextStyle(context),
              ),
              onPressed: () => context.goNamed(AppRoutes.customerHome),
              icon: const Icon(Icons.soup_kitchen_outlined),
              label: Text(l.trackingFindCooks),
            ),
          ],
        ],
      ),
    );
  }
}

class TrackingScaffold extends StatelessWidget {
  const TrackingScaffold({
    super.key,
    required this.child,
    this.order,
    this.footer,
  });
  final Widget child;
  final Order? order;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canPop = context.canPop();
    void back() =>
        canPop ? context.pop() : context.goNamed(AppRoutes.customerHome);
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.goNamed(AppRoutes.customerHome);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: back),
          title: Text(
            order == null
                ? l.trackingTitle
                : l.cookOrderNumber(orderReference(order!.id)),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
          ),
          actions: [
            IconButton(
              key: const Key('profile-button'),
              tooltip: l.profileTooltip,
              onPressed: () => context.pushNamed(AppRoutes.profile),
              icon: const CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.person_outline,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: footer == null
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 648),
                      child: footer,
                    ),
                  ),
                ),
              ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: child,
          ),
        ),
      ),
    );
  }
}

class TrackingUnavailable extends StatelessWidget {
  const TrackingUnavailable({super.key, this.message, this.onRetry});
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: OrderPanel(
          key: const Key('tracking-unavailable'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 44,
                color: AppColors.outline,
              ),
              const SizedBox(height: 16),
              Text(
                message ?? l.trackingUnavailable,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, height: 1.5),
              ),
              const SizedBox(height: 16),
              if (onRetry != null)
                TextButton(
                  key: const Key('tracking-retry'),
                  style: TextButton.styleFrom(
                    textStyle: orderButtonTextStyle(context),
                  ),
                  onPressed: onRetry,
                  child: Text(l.trackingRetry),
                ),
              TextButton(
                style: TextButton.styleFrom(
                  textStyle: orderButtonTextStyle(context),
                ),
                onPressed: () => context.goNamed(AppRoutes.customerHome),
                child: Text(l.trackingBackHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CancelOrder extends StatelessWidget {
  const _CancelOrder({required this.order});
  final Order order;

  Future<void> _confirm(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final controller = context.read<OrderTrackingController>();
    if (!controller.canCancel) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.trackingCancelTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(l.trackingCancelBody),
            if (order.paymentMethod == 'card') ...[
              const SizedBox(height: 12),
              Text(l.trackingCardRefundNote),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('tracking-confirm-cancel'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                textStyle: orderButtonTextStyle(context),
              ),
              onPressed: () => Navigator.pop(sheet, true),
              child: Text(l.trackingCancel),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('tracking-keep-order'),
              style: TextButton.styleFrom(
                textStyle: orderButtonTextStyle(context),
              ),
              onPressed: () => Navigator.pop(sheet, false),
              child: Text(l.trackingKeepOrder),
            ),
          ],
        ),
      ),
    );
    // The action can disappear when the cook accepts while this sheet is open.
    // The scoped controller handles both stale status and route disposal.
    if (confirmed == true) await controller.cancel(order);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = context.watch<OrderTrackingController>();
    return OutlinedButton.icon(
      key: const Key('tracking-cancel'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.error,
        side: const BorderSide(color: AppColors.error),
        textStyle: orderButtonTextStyle(context),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      onPressed: controller.canCancel ? () => _confirm(context) : null,
      icon: controller.isCancelling
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.cancel_outlined),
      label: Text(
        controller.isCancelling ? l.trackingCancelling : l.trackingCancel,
        textAlign: TextAlign.center,
      ),
    );
  }
}
