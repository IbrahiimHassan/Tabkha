import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../cook_orders_controller.dart';
import '../widgets/cook_order_widgets.dart';
import '../widgets/cook_order_item_list.dart';
import '../widgets/mock_order_tools.dart';

class IncomingOrdersScreen extends StatefulWidget {
  const IncomingOrdersScreen({super.key});

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  CookOrderTab _tab = CookOrderTab.newOrders;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = context.watch<CookOrdersController>();
    final orders = controller.ordersFor(_tab);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.cookOrdersKitchenLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF795000),
                letterSpacing: 1,
              ),
            ),
            Text(
              l.cookOrdersTitle,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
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
      bottomNavigationBar: const CookOrdersNavigation(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView.builder(
            key: const Key('cook-orders-list'),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: orders.length + 1,
            itemBuilder: (context, index) {
              if (index > 0) {
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: CookOrderCard(order: orders[index - 1]),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CookKitchenHeading(),
                  const MockOrderTools(),
                  const SizedBox(height: 10),
                  _Tabs(
                    selected: _tab,
                    onChanged: (tab) => setState(() => _tab = tab),
                  ),
                  const SizedBox(height: 16),
                  if (controller.loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (controller.vendorId == null)
                    OrderFailureBanner(message: l.cookOrderPermissionError)
                  else if (controller.streamError != null)
                    OrderFailureBanner(
                      key: const Key('cook-orders-stream-error'),
                      message: l.cookOrdersLoadError,
                      onRetry: controller.retry,
                    )
                  else if (orders.isEmpty)
                    CookOrdersEmpty(tab: _tab)
                  else if (_tab == CookOrderTab.newOrders)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBCB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.saffron,
                            child: Icon(
                              Icons.timer_outlined,
                              color: Color(0xFF795000),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l.cookOrdersNewHint,
                              style: const TextStyle(
                                color: Color(0xFF674500),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class CookKitchenHeading extends StatelessWidget {
  const CookKitchenHeading({super.key});

  @override
  Widget build(BuildContext context) {
    final vendor = context.watch<AuthController>().session.vendor;
    final l = AppLocalizations.of(context);
    final verified =
        vendor?.isVerified == true &&
        vendor?.verificationStatus == VerificationStatus.verified;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: verified ? AppColors.primary : AppColors.outline,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vendor?.kitchenName ?? l.cookOrdersKitchenLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (vendor?.address.isNotEmpty == true) ...[
                  const SizedBox(height: 3),
                  Text(
                    vendor!.address,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (verified) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Tooltip(
                message: l.cookOrdersVerified,
                child: const Icon(
                  Icons.verified,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onChanged});
  final CookOrderTab selected;
  final ValueChanged<CookOrderTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = context.watch<CookOrdersController>();
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final tab in CookOrderTab.values)
              SizedBox(
                width: large
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 8) / 3,
                child: TextButton(
                  key: ValueKey('cook-orders-tab-${tab.name}'),
                  style: TextButton.styleFrom(
                    textStyle: orderButtonTextStyle(context),
                    backgroundColor: selected == tab
                        ? AppColors.herb
                        : Colors.transparent,
                    foregroundColor: selected == tab
                        ? Colors.white
                        : AppColors.onSurface,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => onChanged(tab),
                  child: Semantics(
                    selected: selected == tab,
                    child: Text(
                      '${switch (tab) {
                        CookOrderTab.newOrders => l.cookOrdersNew,
                        CookOrderTab.active => l.cookOrdersActive,
                        CookOrderTab.done => l.cookOrdersDone,
                      }} (${controller.ordersFor(tab).length})',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CookOrdersEmpty extends StatelessWidget {
  const CookOrdersEmpty({super.key, required this.tab});
  final CookOrderTab tab;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return OrderPanel(
      key: const Key('cook-orders-empty'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.surfaceLow,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.soup_kitchen_outlined,
                color: AppColors.primary,
                size: 42,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              switch (tab) {
                CookOrderTab.newOrders => l.cookOrdersEmptyNew,
                CookOrderTab.active => l.cookOrdersEmptyActive,
                CookOrderTab.done => l.cookOrdersEmptyDone,
              },
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              l.cookOrdersEmptyHint,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CookOrderCard extends StatelessWidget {
  const CookOrderCard({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    return OrderPanel(
      key: ValueKey('cook-order-card-${order.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 21,
                backgroundColor: AppColors.surface,
                child: Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tooltip(
                      message: order.id,
                      child: Text(
                        l.cookOrderNumber(orderReference(order.id)),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      orderDate(context, order.createdAt),
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (!large) ...[
                const SizedBox(width: 8),
                OrderStatusChip(status: order.status),
              ],
            ],
          ),
          if (large) ...[
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OrderStatusChip(status: order.status),
            ),
          ],
          const SizedBox(height: 12),
          OrderFulfillment(order: order),
          const SizedBox(height: 8),
          CookOrderItemList(items: order.items),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 14,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Localizations.localeOf(context).languageCode == 'ar'
                        ? 'طريقة الدفع'
                        : 'Payment Method',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.paymentMethod == 'card'
                        ? l.cookOrderCardPayment
                        : l.cookOrderCashPayment,
                    style: const TextStyle(
                      color: Color(0xFF795000),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l.cookOrderTotal,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    orderMoney(context, order.total),
                    style: const TextStyle(
                      fontSize: 23,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (cookOrderActions(order).isNotEmpty)
            CookOrderButtons(order: order),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                textStyle: orderButtonTextStyle(context),
                minimumSize: const Size(48, 48),
              ),
              key: ValueKey('cook-order-details-${order.id}'),
              onPressed: () => context.pushNamed(
                AppRoutes.cookOrderDetails,
                pathParameters: {'orderId': order.id},
              ),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: Text(l.cookOrderViewDetails),
            ),
          ),
        ],
      ),
    );
  }
}
