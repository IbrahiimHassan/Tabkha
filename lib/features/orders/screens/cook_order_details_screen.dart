import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../cook_orders_controller.dart';
import '../widgets/cook_order_widgets.dart';
import '../widgets/cook_order_item_list.dart';

class CookOrderDetailsScreen extends StatelessWidget {
  const CookOrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = context.watch<CookOrdersController>();
    final order = controller.find(orderId);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        surfaceTintColor: Colors.transparent,
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.incomingOrders),
        ),
        title: Text(
          l.cookOrderDetailsTitle,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            key: const Key('profile-button'),
            tooltip: l.profileTooltip,
            onPressed: () => context.pushNamed(AppRoutes.profile),
            icon: const CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person_outline, color: Colors.white, size: 21),
            ),
          ),
        ],
      ),
      bottomNavigationBar: order == null || cookOrderActions(order).isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Container(
                color: AppColors.background,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 648),
                      child: CookOrderButtons(order: order),
                    ),
                  ),
                ),
              ),
            ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: controller.loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    if (controller.streamError != null) ...[
                      OrderFailureBanner(
                        message: l.cookOrdersLoadError,
                        onRetry: controller.retry,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (order == null && controller.streamError == null)
                      OrderPanel(
                        key: const Key('cook-order-missing'),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 44,
                              color: AppColors.outline,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l.cookOrderMissing,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              style: TextButton.styleFrom(
                                textStyle: orderButtonTextStyle(context),
                              ),
                              onPressed: () =>
                                  context.goNamed(AppRoutes.incomingOrders),
                              child: Text(l.cookOrdersViewOrders),
                            ),
                          ],
                        ),
                      ),
                    if (order != null) ...[
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          Tooltip(
                            message: order.id,
                            child: Text(
                              l.cookOrderNumber(orderReference(order.id)),
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OrderStatusChip(status: order.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        orderDate(context, order.createdAt),
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      OrderPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l.cookOrderItemsTitle,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            CookOrderItemList(
                              items: order.items,
                              showPhotos: true,
                            ),
                            const Divider(height: 24),
                            OrderAmount(
                              label: l.cookOrderSubtotal,
                              amount: order.subtotal,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      OrderPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OrderFulfillment(order: order),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  order.paymentMethod == 'card'
                                      ? Icons.credit_card
                                      : Icons.payments_outlined,
                                  color: const Color(0xFF795000),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    order.paymentMethod == 'card'
                                        ? l.cookOrderCardPayment
                                        : l.cookOrderCashPayment,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (order.promoCode != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(l.cookOrderPromo(order.promoCode!)),
                              ),
                            OrderAmount(
                              label: l.cookOrderTotal,
                              amount: order.total,
                              emphasized: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _Earnings(order: order),
                      const SizedBox(height: 16),
                      _Timeline(order: order),
                      if (cookOrderTab(order.status) == CookOrderTab.done) ...[
                        const SizedBox(height: 16),
                        OrderPanel(
                          color: AppColors.surfaceLow,
                          child: Text(
                            l.cookOrderFinished,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _Earnings extends StatelessWidget {
  const _Earnings({required this.order});
  final Order order;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final cancelled =
        order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.rejected;
    final completed =
        order.status == OrderStatus.delivered ||
        order.status == OrderStatus.rated;
    final net = cancelled
        ? 0
        : ((order.subtotal * 100).round() - (order.commission * 100).round()) /
              100;
    return OrderPanel(
      key: const Key('cook-order-earnings'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ar ? 'أرباحك' : 'Your Earnings',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          OrderAmount(label: l.cookOrderSubtotal, amount: order.subtotal),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                l.cookOrderCommission,
                style: const TextStyle(color: AppColors.error, fontSize: 14),
              ),
              Text(
                cancelled
                    ? orderMoney(context, 0)
                    : '−${orderMoney(context, order.commission)}',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  cancelled
                      ? (ar ? 'لا توجد أرباح' : 'No earnings')
                      : completed
                      ? (ar ? 'صافي أرباح الطلب' : 'Net order earnings')
                      : (ar ? 'الصافي عند إكمال الطلب' : 'Net on completion'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  orderMoney(context, net.toDouble()),
                  key: const Key('cook-order-net'),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
            cancelled
                ? (ar
                      ? 'لا تُسجّل إيرادات للطلبات الملغاة أو المرفوضة.'
                      : 'Cancelled or rejected orders do not earn revenue.')
                : completed
                ? (ar
                      ? 'إيرادات هذا الطلب المكتمل، قبل أي سحب أو تحويل.'
                      : 'Revenue from this completed order; no payout is implied.')
                : (ar
                      ? 'تُسجّل الإيرادات بعد توصيل الطلب.'
                      : 'Revenue is recorded after delivery.'),
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OrderPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.cookOrderTimeline,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < order.statusHistory.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    i == order.statusHistory.length - 1
                        ? Icons.radio_button_checked
                        : Icons.check_circle,
                    size: 22,
                    color: AppColors.herb,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          orderStatusLabel(l, order.statusHistory[i].status),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          orderDate(context, order.statusHistory[i].at),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
