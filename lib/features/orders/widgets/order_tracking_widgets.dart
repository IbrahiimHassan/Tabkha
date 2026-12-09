import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendors/vendor_repository.dart';
import '../order_tracking_controller.dart';
import 'cook_order_widgets.dart'
    show OrderPanel, orderDate, orderStatusLabel, orderButtonTextStyle;

String trackingErrorLabel(AppLocalizations l, TrackingFailure error) =>
    switch (error) {
      TrackingFailure.network => l.trackingNetworkError,
      TrackingFailure.stale => l.trackingStaleError,
      TrackingFailure.unavailable => l.trackingUnavailable,
      TrackingFailure.unknown => l.trackingCancelError,
    };

String trackingDescription(AppLocalizations l, Order order) =>
    switch (order.status) {
      OrderStatus.placed => l.trackingPlacedHint,
      OrderStatus.accepted => l.trackingAcceptedHint,
      OrderStatus.preparing => l.trackingPreparingHint,
      OrderStatus.ready =>
        order.deliveryType == 'pickup'
            ? l.trackingReadyPickupHint
            : l.trackingReadyDeliveryHint,
      OrderStatus.outForDelivery => l.trackingDeliveryHint,
      OrderStatus.pickedUp => l.trackingPickedUpHint,
      OrderStatus.delivered || OrderStatus.rated => l.trackingDeliveredHint,
      OrderStatus.rejected => l.trackingRejectedHint,
      OrderStatus.cancelled => l.trackingCancelledHint,
    };

IconData trackingIcon(OrderStatus status) => switch (status) {
  OrderStatus.placed => Icons.receipt_long_outlined,
  OrderStatus.accepted => Icons.check_circle_outline,
  OrderStatus.preparing => Icons.soup_kitchen_outlined,
  OrderStatus.ready => Icons.room_service_outlined,
  OrderStatus.outForDelivery => Icons.delivery_dining,
  OrderStatus.pickedUp => Icons.shopping_bag_outlined,
  OrderStatus.delivered || OrderStatus.rated => Icons.done_all,
  OrderStatus.rejected || OrderStatus.cancelled => Icons.cancel_outlined,
};

class TrackingKitchenHeader extends StatefulWidget {
  const TrackingKitchenHeader({super.key, required this.vendorId});
  final String vendorId;

  @override
  State<TrackingKitchenHeader> createState() => _TrackingKitchenHeaderState();
}

class _TrackingKitchenHeaderState extends State<TrackingKitchenHeader> {
  late final Future<Vendor?> _vendor = _load();

  Future<Vendor?> _load() async {
    try {
      return await context.read<VendorRepository>().get(widget.vendorId);
    } catch (_) {
      // Tracking stays available if a kitchen is no longer publicly readable.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<Vendor?>(
      future: _vendor,
      builder: (context, snapshot) {
        final vendor = snapshot.data;
        return OrderPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.surfaceLow,
                    foregroundColor: AppColors.primary,
                    child: Icon(Icons.soup_kitchen_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vendor?.kitchenName ?? l.trackingKitchen,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (vendor?.address.isNotEmpty == true) ...[
                          const SizedBox(height: 5),
                          Text(
                            vendor!.address,
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (vendor?.isVerified == true &&
                  vendor?.verificationStatus == VerificationStatus.verified)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    key: const Key('tracking-view-kitchen'),
                    style: TextButton.styleFrom(
                      textStyle: orderButtonTextStyle(context),
                    ),
                    onPressed: () => context.pushNamed(
                      AppRoutes.cookProfile,
                      pathParameters: {'vendorId': widget.vendorId},
                    ),
                    icon: const Icon(Icons.storefront_outlined, size: 18),
                    label: Text(l.trackingViewKitchen),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class TrackingStatusPanel extends StatelessWidget {
  const TrackingStatusPanel({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final declined =
        order.status == OrderStatus.rejected ||
        order.status == OrderStatus.cancelled;
    final delivered =
        order.status == OrderStatus.delivered ||
        order.status == OrderStatus.rated;
    final deliveredAt = order.statusHistory
        .where((e) => e.status == OrderStatus.delivered)
        .lastOrNull
        ?.at;
    final foreground = declined ? AppColors.error : AppColors.primary;
    return OrderPanel(
      key: ValueKey('tracking-status-${order.status.value}'),
      color: declined
          ? AppColors.errorContainer.withValues(alpha: 0.65)
          : AppColors.surfaceLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(trackingIcon(order.status), color: foreground, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  order.status == OrderStatus.rejected
                      ? l.trackingRejectedTitle
                      : orderStatusLabel(l, order.status),
                  style: TextStyle(
                    color: foreground,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            trackingDescription(l, order),
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
          if (delivered) ...[
            const SizedBox(height: 16),
            Text(
              l.trackingEnjoyMeal,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (deliveredAt != null) ...[
              const SizedBox(height: 8),
              Text(
                l.trackingDeliveredAt(orderDate(context, deliveredAt)),
                style: const TextStyle(color: AppColors.primary, fontSize: 14),
              ),
            ],
          ],
          if (declined && order.paymentMethod == 'card') ...[
            const SizedBox(height: 12),
            Text(
              l.trackingCardRefundNote,
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
          ],
          if (declined && order.paymentMethod == 'cash') ...[
            const SizedBox(height: 12),
            Text(l.trackingNoCashDue, style: const TextStyle(fontSize: 14)),
          ],
        ],
      ),
    );
  }
}

class TrackingTimeline extends StatelessWidget {
  const TrackingTimeline({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final stopped =
        order.status == OrderStatus.rejected ||
        order.status == OrderStatus.cancelled;
    final stages = stopped
        ? order.statusHistory.map((e) => e.status).toList()
        : trackingStages(order.deliveryType);
    final current = stopped
        ? stages.length - 1
        : order.status == OrderStatus.rated
        ? stages.length - 1
        : stages.indexOf(order.status);
    return OrderPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            stopped ? l.trackingHistory : l.trackingProgress,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < stages.length; i++)
            _Stage(
              key: ValueKey('tracking-stage-${stages[i].value}'),
              status: stages[i],
              at: stopped
                  ? order.statusHistory[i].at
                  : order.statusHistory
                        .where((e) => e.status == stages[i])
                        .lastOrNull
                        ?.at,
              completed:
                  i < current ||
                  order.status == OrderStatus.delivered ||
                  order.status == OrderStatus.rated,
              current: i == current,
              last: i == stages.length - 1,
            ),
        ],
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    super.key,
    required this.status,
    required this.at,
    required this.completed,
    required this.current,
    required this.last,
  });
  final OrderStatus status;
  final DateTime? at;
  final bool completed;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final active = completed || current;
    final stopped =
        status == OrderStatus.rejected || status == OrderStatus.cancelled;
    final foreground = stopped ? AppColors.error : AppColors.herb;
    final l = AppLocalizations.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: active ? foreground : AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    completed ? Icons.check : trackingIcon(status),
                    color: active ? Colors.white : AppColors.outline,
                    size: 17,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 2,
                        color: completed
                            ? AppColors.herb
                            : AppColors.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 24, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    orderStatusLabel(l, status),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                      color: active
                          ? AppColors.onSurface
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (at != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      orderDate(context, at!),
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  if (current && !completed && !stopped) ...[
                    const SizedBox(height: 5),
                    Text(
                      l.trackingCurrentStage,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
