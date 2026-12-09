import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/checkout.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../cart/cart_controller.dart';
import '../checkout_controller.dart';
import '../widgets/checkout_widgets.dart';

class OrderPlacedScreen extends StatefulWidget {
  const OrderPlacedScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderPlacedScreen> createState() => _OrderPlacedScreenState();
}

class _OrderPlacedScreenState extends State<OrderPlacedScreen> {
  late final _receipt = context.read<CheckoutController>().getReceipt(
    widget.orderId,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final customerId = context.watch<CartController>().customerId;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.goNamed(AppRoutes.customerHome);
      },
      child: FutureBuilder<CheckoutReceipt?>(
        future: _receipt,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final receipt = snapshot.data;
          if (receipt == null || receipt.order.customerId != customerId) {
            return CheckoutScaffold(
              title: l.checkoutReceiptTitle,
              showBack: false,
              children: [
                const SizedBox(height: 80),
                Text(l.checkoutMissingOrder, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.goNamed(AppRoutes.customerHome),
                  child: Text(l.checkoutBackHome),
                ),
              ],
            );
          }
          return CheckoutScaffold(
            title: '',
            showBack: false,
            children: [
              const SizedBox(height: 12),
              if (context.read<CheckoutController>().isSimulated) ...[
                CheckoutNotice(
                  title: l.mockCheckoutTitle,
                  message: l.mockCheckoutBody,
                ),
                const SizedBox(height: 16),
              ],
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: .75, end: 1),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 136,
                    height: 136,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFCEF6DF),
                        width: 9,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A005235),
                          blurRadius: 20,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 64,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: CheckoutBadge(
                  l.checkoutBrand,
                  icon: Icons.favorite_border,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l.checkoutOrderPlaced,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.checkoutOrderPending(receipt.kitchenName),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 28),
              _ReceiptCard(receipt: receipt),
              const SizedBox(height: 22),
              CheckoutAction(
                key: const Key('checkout-track-order'),
                label: l.trackingTrackOrder,
                onPressed: () => context.goNamed(
                  AppRoutes.orderTracking,
                  pathParameters: {'orderId': receipt.order.id},
                ),
              ),
              const SizedBox(height: 12),
              CheckoutAction(
                key: const Key('checkout-view-receipt'),
                label: l.checkoutViewDetails,
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  useSafeArea: true,
                  isScrollControlled: true,
                  backgroundColor: AppColors.background,
                  builder: (_) => _ReceiptDetails(receipt: receipt),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('checkout-back-home'),
                style: OutlinedButton.styleFrom(
                  textStyle: checkoutButtonStyle(context),
                ),
                onPressed: () => context.goNamed(AppRoutes.customerHome),
                child: Text(l.checkoutBackHome),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.receipt});
  final CheckoutReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reference = receipt.order.id.split('-').last.toUpperCase();
    final delivery = receipt.draft.deliveryMethod == DeliveryMethod.delivery;
    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckoutBadge(l.checkoutOrderLabel(reference), icon: Icons.circle),
          const SizedBox(height: 18),
          CheckoutNotice(message: l.checkoutAwaitingCook, icon: Icons.schedule),
          const SizedBox(height: 18),
          _DetailRow(
            icon: delivery ? Icons.moped : Icons.storefront_outlined,
            title: l.checkoutDeliveryMethod,
            value: delivery ? l.checkoutCookDelivers : l.checkoutPickup,
          ),
          const SizedBox(height: 18),
          _DetailRow(
            icon: Icons.payments_outlined,
            title: l.checkoutPaymentMethod,
            value: receipt.draft.paymentMethod == CheckoutPaymentMethod.card
                ? l.checkoutCard
                : delivery
                ? l.checkoutCash
                : l.checkoutCashPickup,
          ),
          const SizedBox(height: 22),
          const Divider(color: AppColors.surface),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  l.checkoutTotal,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  checkoutMoney(context, receipt.quote.totalCents),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        backgroundColor: AppColors.surface,
        child: Icon(icon, color: AppColors.primary, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: AppColors.outline),
            ),
            const SizedBox(height: 5),
            Text(value, style: const TextStyle(fontSize: 14, height: 1.5)),
          ],
        ),
      ),
    ],
  );
}

class _ReceiptDetails extends StatelessWidget {
  const _ReceiptDetails({required this.receipt});
  final CheckoutReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckoutHeading(l.checkoutReceiptTitle),
            Text(
              receipt.kitchenName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            for (final item in receipt.order.items)
              CheckoutAmountRow(
                '${item.quantity}× ${item.name}',
                (item.price * item.quantity * 100).round(),
              ),
            const Divider(height: 26),
            CheckoutAmountRow(l.cartSubtotal, receipt.quote.subtotalCents),
            CheckoutAmountRow(l.cartDelivery, receipt.quote.deliveryFeeCents),
            if (receipt.order.promoCode != null)
              CheckoutAmountRow(
                l.cartDiscount(receipt.order.promoCode!),
                receipt.quote.discountCents,
                discount: true,
              ),
            CheckoutAmountRow(l.checkoutTotal, receipt.quote.totalCents),
            if (receipt.draft.deliveryMethod == DeliveryMethod.delivery &&
                receipt.draft.address != null) ...[
              const SizedBox(height: 18),
              _DetailRow(
                icon: Icons.location_on_outlined,
                title: l.checkoutDeliveryAddress,
                value: [
                  receipt.draft.address!.street,
                  receipt.draft.address!.details,
                ].where((text) => text.isNotEmpty).join('\n'),
              ),
            ],
            const SizedBox(height: 18),
            _DetailRow(
              icon: Icons.schedule,
              title: l.checkoutScheduledFor,
              value: receipt.draft.scheduledFor == null
                  ? l.checkoutAsap
                  : DateFormat.MMMd(l.localeName)
                        .add_jm()
                        .format(receipt.draft.scheduledFor!),
            ),
          ],
        ),
      ),
    );
  }
}
