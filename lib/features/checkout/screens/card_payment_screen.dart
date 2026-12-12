import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/checkout.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../cart/cart_controller.dart';
import '../card_input.dart';
import '../card_payment.dart';
import '../checkout_controller.dart';
import '../widgets/checkout_widgets.dart';
import '../widgets/payment_card_preview.dart';
import 'card_authentication_screen.dart';

class CardPaymentScreen extends StatefulWidget {
  const CardPaymentScreen({super.key});
  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _holder = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _cvvFocus = FocusNode();
  CheckoutController? _checkout;
  CartController? _cart;
  String? _customerId;
  String? _vendorId;
  CardPaymentSession? _observedSession;
  Timer? _expiryTimer;

  @override
  void initState() {
    super.initState();
    for (final controller in [_number, _holder, _expiry, _cvv]) {
      controller.addListener(_redraw);
    }
    _cvvFocus.addListener(_redraw);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkout != null) return;
    _checkout = context.read<CheckoutController>()
      ..addListener(_sessionChanged);
    _cart = context.read<CartController>()..addListener(_customerChanged);
    _customerId = _cart!.customerId;
    _vendorId = _cart!.state.vendor?.uid;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_prepare());
    });
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  void _sessionChanged() {
    final session = _checkout!.cardSession;
    if (identical(session, _observedSession)) return;
    _observedSession = session;
    _expiryTimer?.cancel();
    if (session != null && !session.confirmationPending && !session.isExpired) {
      _expiryTimer = Timer(
        session.expiresAt.difference(DateTime.now()),
        _redraw,
      );
    }
  }

  void _customerChanged() {
    if (_customerId == _cart!.customerId &&
        _vendorId == _cart!.state.vendor?.uid) {
      return;
    }
    _customerId = _cart!.customerId;
    _vendorId = _cart!.state.vendor?.uid;
    _cvvFocus.unfocus();
    for (final controller in [_number, _holder, _expiry, _cvv]) {
      controller.clear();
    }
    _expiryTimer?.cancel();
  }

  Future<void> _prepare() async {
    final checkout = _checkout!;
    if (checkout.draft.paymentMethod != CheckoutPaymentMethod.card) {
      checkout.update(paymentMethod: CheckoutPaymentMethod.card);
    }
    await checkout.prepareCardPayment();
  }

  Future<void> _pay() async {
    final checkout = _checkout!;
    if (!checkout.cardConfirmationPending) {
      if (checkout.cardSession == null || checkout.cardSession!.isExpired) {
        await _prepare();
        return;
      }
      if (!(_form.currentState?.validate() ?? false)) return;
    }
    final expiry = cardDigits(_expiry.text);
    final details = checkout.cardConfirmationPending
        ? null
        : CardPaymentDetails(
            number: cardDigits(_number.text),
            holder: _holder.text.trim(),
            expiryMonth: expiry.substring(0, 2),
            expiryYear: expiry.substring(2),
            cvv: cardDigits(_cvv.text),
          );
    FocusManager.instance.primaryFocus?.unfocus();
    _cvv.clear();
    final receipt = await checkout.submit(
      card: details,
      authenticate: (url) async {
        if (!mounted) return;
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => CardAuthenticationScreen(challengeUrl: url),
          ),
        );
      },
    );
    if (mounted && receipt != null) {
      context.goNamed(
        AppRoutes.orderPlaced,
        pathParameters: {'orderId': receipt.order.id},
      );
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _checkout?.removeListener(_sessionChanged);
    _cart?.removeListener(_customerChanged);
    _cvvFocus.dispose();
    for (final controller in [_number, _holder, _expiry, _cvv]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field({
    required String label,
    required String fieldKey,
    required TextEditingController controller,
    required IconData icon,
    required String? Function(String?) validator,
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
    FocusNode? focusNode,
    bool obscure = false,
    TextInputAction action = TextInputAction.next,
    VoidCallback? onSubmitted,
    double? labelHeight,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: labelHeight,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: Key(fieldKey),
          controller: controller,
          focusNode: focusNode,
          textDirection: TextDirection.ltr,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          textInputAction: action,
          onFieldSubmitted: (_) => onSubmitted?.call(),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) =>
              _checkout?.isSubmitting == true ? null : validator(value),
          obscureText: obscure,
          enableSuggestions: false,
          autocorrect: false,
          enableIMEPersonalizedLearning: false,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            errorMaxLines: 3,
            prefixIcon: Icon(icon, size: 22, color: AppColors.primary),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Color(0xFFE8F0E8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final checkout = context.watch<CheckoutController>();
    final cart = context.watch<CartController>();
    final session = checkout.cardSession;
    final pending = checkout.cardConfirmationPending;
    final compactCard =
        _cvvFocus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0;
    final scaledLabel = MediaQuery.textScalerOf(context).scale(14);
    final pairLabelHeight = l.localeName.startsWith('ar') || scaledLabel > 16
        ? scaledLabel * 3
        : null;
    final ready = session != null && !session.isExpired && !pending;
    final error =
        checkout.backendError ?? checkoutErrorText(context, checkout.error);
    final label = checkout.isSubmitting
        ? l.checkoutPaymentProcessing
        : pending
        ? l.cardCheckStatus
        : checkout.isPreparingCard
        ? l.cardPreparing
        : ready
        ? l.checkoutPaymentTitle
        : l.cardRetryPrepare;
    return CheckoutScaffold(
      title: l.checkoutPaymentTitle,
      busy: checkout.isBusy,
      pinnedHeader: cart.state.isEmpty && !pending
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(
                children: [
                  if (!compactCard) ...[
                    CheckoutNotice(
                      title: checkout.isSimulated
                          ? l.mockCheckoutTitle
                          : l.checkoutSandboxMode,
                      message: checkout.isSimulated
                          ? l.mockCheckoutBody
                          : l.checkoutSandboxBody,
                      warning: true,
                    ),
                    const SizedBox(height: 24),
                  ],
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 568),
                      child: PaymentCardPreview(
                        number: _number.text,
                        holder: _holder.text,
                        expiry: _expiry.text,
                        cvv: cardDigits(_cvv.text),
                        showBack: _cvvFocus.hasFocus,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      footer: cart.state.isEmpty && !pending
          ? null
          : CheckoutAction(
              key: const Key('card-pay'),
              label: label,
              amountCents: checkout.paymentQuote.totalCents,
              busy: checkout.isBusy,
              icon: pending ? Icons.refresh : Icons.lock_outline,
              onPressed: checkout.isAvailable && !checkout.isBusy ? _pay : null,
            ),
      children: [
        if (cart.state.isEmpty && !pending)
          CheckoutNotice(message: l.checkoutEmptyBody)
        else ...[
          if (checkout.isPreparingCard)
            CheckoutNotice(message: l.cardPreparing, icon: Icons.hourglass_top)
          else if (pending)
            CheckoutNotice(
              message: checkout.error == CheckoutError.paymentReview
                  ? l.cardPaymentReview
                  : l.cardConfirmationPending,
              icon: Icons.hourglass_top,
            )
          else if (ready)
            Form(
              key: _form,
              child: AutofillGroup(
                onDisposeAction: AutofillContextAction.cancel,
                child: Column(
                  children: [
                    _field(
                      label: l.cardNumber,
                      fieldKey: 'card-number',
                      controller: _number,
                      icon: Icons.credit_card,
                      hint: '0000 0000 0000 0000',
                      keyboardType: TextInputType.number,
                      formatters: [CardNumberFormatter()],
                      validator: (value) => validCardNumber(value ?? '')
                          ? null
                          : l.cardNumberInvalid,
                    ),
                    _field(
                      label: l.cardHolder,
                      fieldKey: 'card-holder',
                      controller: _holder,
                      icon: Icons.badge_outlined,
                      hint: l.cardHolderPlaceholder,
                      formatters: [LengthLimitingTextInputFormatter(100)],
                      validator: (value) =>
                          value != null && value.trim().isNotEmpty
                          ? null
                          : l.cardHolderRequired,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _field(
                            label: l.cardExpiry,
                            labelHeight: pairLabelHeight,
                            fieldKey: 'card-expiry',
                            controller: _expiry,
                            icon: Icons.calendar_today_outlined,
                            hint: 'MM/YY',
                            keyboardType: TextInputType.number,
                            formatters: [CardExpiryFormatter()],
                            validator: (value) => validCardExpiry(value ?? '')
                                ? null
                                : l.cardExpiryInvalid,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _field(
                            label: l.cardCvv,
                            labelHeight: pairLabelHeight,
                            fieldKey: 'card-cvv',
                            controller: _cvv,
                            focusNode: _cvvFocus,
                            icon: Icons.lock_outline,
                            hint: '123',
                            action: TextInputAction.done,
                            onSubmitted: () => unawaited(_pay()),
                            keyboardType: TextInputType.number,
                            formatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp('[0-9?-??-?]'),
                              ),
                              LengthLimitingTextInputFormatter(4),
                            ],
                            validator: (value) =>
                                cardDigits(value ?? '').length ==
                                    cardCvvLength(_number.text)
                                ? null
                                : l.cardCvvInvalid,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l.cardSecurityNote,
                            style: const TextStyle(fontSize: 12, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else if (session?.isExpired ?? false)
            CheckoutNotice(message: l.cardSessionExpired, warning: true),
          if (checkout.isSubmitting) ...[
            const SizedBox(height: 20),
            CheckoutNotice(
              message: l.checkoutPaymentProcessingBody,
              icon: Icons.hourglass_top,
            ),
          ],
          if (error != null &&
              checkout.error != CheckoutError.paymentPending &&
              checkout.error != CheckoutError.paymentReview) ...[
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
          const SizedBox(height: 24),
          ExpansionTile(
            key: const PageStorageKey('card-test-details'),
            tilePadding: EdgeInsets.zero,
            title: Text(
              l.checkoutTestCardLabel,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  '5123 4567 8901 2346',
                  textDirection: TextDirection.ltr,
                ),
                subtitle: Text(l.checkoutTestCardDetails),
                trailing: IconButton(
                  tooltip: l.checkoutCopyCard,
                  icon: const Icon(Icons.copy_outlined, size: 20),
                  onPressed: () => Clipboard.setData(
                    const ClipboardData(text: '5123456789012346'),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        TextButton(
          key: const Key('card-return-checkout'),
          style: TextButton.styleFrom(textStyle: checkoutButtonStyle(context)),
          onPressed: checkout.isBusy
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
