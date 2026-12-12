import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/orders/order_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../order_tracking_controller.dart';
import 'cook_order_widgets.dart'
    show OrderPanel, orderReference, orderStatusLabel, orderButtonTextStyle;

/// Resume current orders after leaving checkout or restarting the app.
class ActiveOrderTracking extends StatelessWidget {
  const ActiveOrderTracking({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().session.user;
    final orders = context.read<OrderRepository?>();
    if (user?.role != UserRole.customer || orders == null) {
      return const SizedBox.shrink();
    }
    return _ActiveOrders(
      key: ValueKey(user!.uid),
      customerId: user.uid,
      orders: orders,
    );
  }
}

class _ActiveOrders extends StatefulWidget {
  const _ActiveOrders({
    super.key,
    required this.customerId,
    required this.orders,
  });
  final String customerId;
  final OrderRepository orders;

  @override
  State<_ActiveOrders> createState() => _ActiveOrdersState();
}

class _ActiveOrdersState extends State<_ActiveOrders> {
  late Stream<List<Order>> _stream = widget.orders.watchForCustomer(
    widget.customerId,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StreamBuilder<List<Order>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: OrderPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.trackingActiveLoadError),
                  TextButton(
                    style: TextButton.styleFrom(
                      textStyle: orderButtonTextStyle(context),
                    ),
                    onPressed: () => setState(
                      () => _stream = widget.orders.watchForCustomer(
                        widget.customerId,
                      ),
                    ),
                    child: Text(l.trackingRetry),
                  ),
                ],
              ),
            ),
          );
        }
        final active =
            (snapshot.data ?? [])
                .where(
                  (o) =>
                      o.customerId == widget.customerId &&
                      !isTrackingFinished(o.status),
                )
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return Column(
          children: [
            for (final order in active)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OrderPanel(
                  color: AppColors.surfaceLow,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l.trackingActiveTitle,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${l.cookOrderNumber(orderReference(order.id))} · ${orderStatusLabel(l, order.status)}',
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          key: ValueKey('track-active-${order.id}'),
                          style: TextButton.styleFrom(
                            textStyle: orderButtonTextStyle(context),
                          ),
                          onPressed: () => context.pushNamed(
                            AppRoutes.orderTracking,
                            pathParameters: {'orderId': order.id},
                          ),
                          icon: const Icon(
                            Icons.receipt_long_outlined,
                            size: 18,
                          ),
                          label: Text(l.trackingTrackOrder),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
