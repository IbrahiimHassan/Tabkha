import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/checkout.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../cart/cart_controller.dart';
import '../checkout_controller.dart';
import '../widgets/checkout_widgets.dart';

class CardPaymentScreen extends StatelessWidget {
  const CardPaymentScreen({super.key});
  Future<void> _pay(BuildContext context) async {
    final checkout = context.read<CheckoutController>();
    if (checkout.draft.paymentMethod != CheckoutPaymentMethod.card) {
      checkout.update(paymentMethod: CheckoutPaymentMethod.card);
    }
    final receipt = await checkout.submit();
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
    final error =
        checkout.backendError ?? checkoutErrorText(context, checkout.error);
    return CheckoutScaffold(
      title: l.checkoutPaymentTitle,
      busy: checkout.isSubmitting,
      footer: cart.state.isEmpty
          ? null
          : CheckoutAction(
              key: const Key('card-pay'),
              label: checkout.isSubmitting
                  ? l.checkoutPaymentProcessing
                  : l.checkoutPaymentTitle,
              amountCents: checkout.quote.totalCents,
              busy: checkout.isSubmitting,
              icon: Icons.lock_outline,
              onPressed: checkout.isAvailable ? () => _pay(context) : null,
            ),
      children: [
        if (cart.state.isEmpty)
          CheckoutNotice(message: l.checkoutEmptyBody)
        else ...[
          CheckoutNotice(
            title: l.checkoutSandboxMode,
            message: l.checkoutSandboxBody,
            warning: true,
          ),
          const SizedBox(height: 20),
          CheckoutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CheckoutHeading(l.checkoutSecureTitle),
                Text(
                  l.checkoutSecureBody,
                  style: const TextStyle(fontSize: 13, height: 1.6),
                ),
                const Divider(height: 32, color: AppColors.surface),
                Text(
                  cart.state.vendor!.kitchenName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                CheckoutAmountRow(l.checkoutTotal, checkout.quote.totalCents),
              ],
            ),
          ),
          const SizedBox(height: 20),
          CheckoutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CheckoutHeading(l.checkoutTestCardLabel),
                Row(
                  children: [
                    const Expanded(
                      child: SelectableText(
                        '5123 4567 8901 2346',
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                    IconButton(
                      tooltip: l.checkoutCopyCard,
                      onPressed: () => Clipboard.setData(
                        const ClipboardData(text: '5123456789012346'),
                      ),
                      icon: const Icon(Icons.copy_outlined, size: 20),
                    ),
                  ],
                ),
                Text(
                  l.checkoutTestCardDetails,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (checkout.isSubmitting) ...[
            const SizedBox(height: 20),
            CheckoutNotice(
              message: l.checkoutPaymentProcessingBody,
              icon: Icons.hourglass_top,
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 20),
            CheckoutNotice(
              key: const Key('card-payment-error'),
              title: checkout.error == CheckoutError.paymentDeclined
                  ? l.checkoutPaymentFailed
                  : null,
              message: error,
              isError: true,
              icon: Icons.error_outline,
            ),
          ],
        ],
        const SizedBox(height: 20),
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
