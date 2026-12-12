import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendors/vendor_repository.dart';
import '../order_tracking_controller.dart';
import 'cook_order_widgets.dart' show OrderPanel, orderDate, orderStatusLabel;

class TrackingPanel extends StatelessWidget {
  const TrackingPanel({
    super.key,
    required this.child,
    this.color = Colors.white,
  });
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .025),
          blurRadius: 3,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}

String _trackingText(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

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
        return TrackingPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _KitchenPhoto(url: vendor?.kitchenPhotoUrls.firstOrNull),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              vendor?.kitchenName ?? l.trackingKitchen,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (vendor?.isVerified == true &&
                                vendor?.verificationStatus ==
                                    VerificationStatus.verified)
                              Container(
                                key: const Key('tracking-verified'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLow,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.verified_outlined,
                                      size: 12,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      l.homeVerified,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (vendor?.address.isNotEmpty == true) ...[
                          const SizedBox(height: 5),
                          Text(
                            vendor!.address,
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (vendor?.isVerified == true &&
                      vendor?.verificationStatus == VerificationStatus.verified)
                    IconButton(
                      key: const Key('tracking-view-kitchen'),
                      tooltip: l.trackingViewKitchen,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => context.pushNamed(
                        AppRoutes.cookProfile,
                        pathParameters: {'vendorId': widget.vendorId},
                      ),
                      icon: const Icon(Icons.storefront_outlined, size: 20),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KitchenPhoto extends StatelessWidget {
  const _KitchenPhoto({this.url});
  final String? url;
  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: AppColors.surfaceLow,
      child: const Icon(Icons.soup_kitchen_outlined, color: AppColors.primary),
    );
    final photo = url == null || url!.isEmpty
        ? placeholder
        : url!.startsWith('assets/')
        ? Image.asset(
            url!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          )
        : Uri.tryParse(url!)?.scheme == 'https'
        ? Image.network(
            url!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          )
        : placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        key: const Key('tracking-kitchen-photo'),
        width: 48,
        height: 48,
        child: photo,
      ),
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
    final terminal = isTrackingFinished(order.status);
    final stages = stopped
        ? order.statusHistory.map((e) => e.status).toList()
        : trackingStages(order.deliveryType);
    final current = stopped || order.status == OrderStatus.rated
        ? stages.length - 1
        : stages.indexOf(order.status);
    return TrackingPanel(
      key: terminal ? null : ValueKey('tracking-status-${order.status.value}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                stopped ? l.trackingHistory : l.trackingProgress,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!terminal)
                Text(
                  orderStatusLabel(l, order.status),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF835400),
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < stages.length; i++)
            _Stage(
              key: ValueKey('tracking-stage-${stages[i].value}'),
              order: order,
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
    required this.order,
    required this.status,
    required this.at,
    required this.completed,
    required this.current,
    required this.last,
  });
  final Order order;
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
    final foreground = stopped ? AppColors.error : AppColors.primary;
    final l = AppLocalizations.of(context);
    final highlight = current && !completed && !stopped;
    final description = highlight
        ? trackingDescription(l, order)
        : !completed
        ? null
        : switch (status) {
            OrderStatus.placed => _trackingText(
              context,
              'Kitchen received your order',
              'استلم المطبخ طلبك',
            ),
            OrderStatus.accepted => _trackingText(
              context,
              'Confirmed by the kitchen',
              'تم التأكيد بواسطة المطبخ',
            ),
            _ => null,
          };
    final locale = Localizations.localeOf(context).languageCode;
    final date = at?.toLocal();
    final sameDay =
        date != null &&
        date.year == order.createdAt.toLocal().year &&
        date.month == order.createdAt.toLocal().month &&
        date.day == order.createdAt.toLocal().day;
    final time = date == null
        ? null
        : (sameDay ? DateFormat.jm(locale) : DateFormat.MMMd(locale).add_jm())
              .format(date);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 27,
            child: Column(
              children: [
                Container(
                  width: 25,
                  height: 25,
                  decoration: BoxDecoration(
                    color: active ? foreground : AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    completed ? Icons.check : trackingIcon(status),
                    color: active ? Colors.white : const Color(0xFF8DAB9C),
                    size: 15,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 2,
                        color: completed
                            ? AppColors.primary
                            : AppColors.surface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Container(
                padding: EdgeInsets.all(highlight ? 10 : 0),
                decoration: highlight
                    ? BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(9),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 10,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          orderStatusLabel(l, status),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: current
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: active
                                ? AppColors.onSurface
                                : AppColors.outline,
                          ),
                        ),
                        if (time != null)
                          Semantics(
                            label: orderDate(context, at!),
                            excludeSemantics: true,
                            child: Text(
                              time,
                              style: TextStyle(
                                fontSize: 11,
                                color: current
                                    ? AppColors.primary
                                    : AppColors.outline,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: highlight
                              ? AppColors.onSurface
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
