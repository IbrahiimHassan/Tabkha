import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/checkout.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../cart/cart_controller.dart';
import '../checkout_controller.dart';
import '../widgets/checkout_widgets.dart';

/// Preview of the payment handoff. Card entry belongs to the Paymob SDK once
/// the deployed intention and webhook endpoints have been connected.
class CardPaymentScreen extends StatelessWidget {
  const CardPaymentScreen({super.key});

  Future<void> _pay(BuildContext context, {bool decline = false}) async {
    final checkout = context.read<CheckoutController>();
    if (checkout.draft.paymentMethod != CheckoutPaymentMethod.card) {
      checkout.update(paymentMethod: CheckoutPaymentMethod.card);
    }
    final receipt = await checkout.submit(declinePreviewPayment: decline);
    if (context.mounted && receipt != null) {
      context.goNamed(
        AppRoutes.orderPlaced,
        pathParameters: {'orderId': receipt.order.id},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final checkout = context.watch<CheckoutController>();
    final cart = context.watch<CartController>();
    if (cart.state.isEmpty) {
      return CheckoutScaffold(
        title: l.checkoutPaymentTitle,
        children: [
          CheckoutNotice(message: l.checkoutEmptyBody),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => context.goNamed(AppRoutes.cart),
            child: Text(l.checkoutViewCart),
          ),
        ],
      );
    }
    final error = checkoutErrorText(context, checkout.error);
    final available =
        checkout.isPreview && checkout.isAvailable && !cart.state.isEmpty;
    return CheckoutScaffold(
      title: l.checkoutPaymentTitle,
      busy: checkout.isSubmitting,
      footer: CheckoutAction(
        key: const Key('card-preview-pay'),
        label: checkout.isSubmitting
            ? l.checkoutPaymentProcessing
            : l.checkoutPreviewPay,
        amountCents: cart.state.isEmpty ? null : checkout.quote.totalCents,
        busy: checkout.isSubmitting,
        icon: Icons.lock_outline,
        onPressed: available ? () => _pay(context) : null,
      ),
      children: [
        CheckoutNotice(
          title: l.checkoutPaymentPreview,
          message: checkout.isPreview
              ? l.checkoutPaymentPreviewBody
              : l.checkoutPaymobPending,
          warning: true,
        ),
        const SizedBox(height: 24),
        const _PreviewCard(),
        const SizedBox(height: 24),
        CheckoutCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.checkoutSecureTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l.checkoutSecureBody,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const Divider(color: AppColors.surface, height: 30),
              if (cart.state.vendor != null) ...[
                Text(
                  cart.state.vendor!.kitchenName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              CheckoutAmountRow(l.checkoutTotal, checkout.quote.totalCents),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: checkout.isSubmitting
              ? CheckoutCard(
                  key: const Key('card-processing'),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      const CircularProgressIndicator(),
                      const SizedBox(height: 20),
                      Text(
                        l.checkoutPaymentProcessing,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.checkoutPaymentProcessingBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                )
              : error == null
              ? const SizedBox.shrink()
              : CheckoutNotice(
                  key: const Key('card-payment-error'),
                  title: checkout.error == CheckoutError.paymentDeclined
                      ? l.checkoutPaymentFailed
                      : null,
                  message: error,
                  warning: true,
                  isError: true,
                  icon: Icons.error_outline,
                ),
        ),
        const SizedBox(height: 16),
        if (available)
          TextButton(
            key: const Key('card-preview-decline'),
            style: TextButton.styleFrom(
              textStyle: checkoutButtonStyle(context),
            ),
            onPressed: checkout.isSubmitting
                ? null
                : () => _pay(context, decline: true),
            child: Text(l.checkoutPreviewDecline),
          ),
        TextButton(
          key: const Key('card-return-checkout'),
          style: TextButton.styleFrom(textStyle: checkoutButtonStyle(context)),
          onPressed: checkout.isSubmitting
              ? null
              : () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.goNamed(AppRoutes.checkout);
                  }
                },
          child: Text(l.checkoutReturn),
        ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.herb, AppColors.primary, Color(0xFF003B2A)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24005235),
            blurRadius: 22,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.soup_kitchen_outlined,
                color: AppColors.mint,
                size: 25,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tabkha',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.contactless_outlined,
                color: Colors.white70,
                size: 28,
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            width: 42,
            height: 31,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFDA82), AppColors.saffron],
              ),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Icon(
              Icons.memory_outlined,
              color: Color(0xFF987020),
              size: 25,
            ),
          ),
          const SizedBox(height: 20),
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '••••  ••••  ••••  2346',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 25,
                letterSpacing: 2,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l.checkoutCardHolder,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.mint,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 10,
            children: [
              Text(
                l.checkoutCardHolderValue,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                l.checkoutTestCard,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.mint,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
