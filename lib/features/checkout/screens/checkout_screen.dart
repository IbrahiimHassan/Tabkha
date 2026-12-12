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

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late final List<DateTime> _slots = _upcomingSlots();

  List<DateTime> _upcomingSlots() {
    final start = DateTime.now().add(const Duration(minutes: 45));
    final first = DateTime(
      start.year,
      start.month,
      start.day,
      start.hour,
    ).add(Duration(minutes: ((start.minute / 30).ceil()) * 30));
    return List.generate(3, (i) => first.add(Duration(minutes: i * 30)));
  }

  Future<void> _continue() async {
    final checkout = context.read<CheckoutController>();
    if (!checkout.validate()) return;
    if (checkout.draft.paymentMethod == CheckoutPaymentMethod.card) {
      await context.pushNamed(AppRoutes.cardPayment);
      return;
    }
    final receipt = await checkout.submit();
    if (mounted && receipt != null) {
      context.goNamed(
        AppRoutes.orderPlaced,
        pathParameters: {'orderId': receipt.order.id},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartController>();
    final checkout = context.watch<CheckoutController>();
    final state = cart.state;
    final draft = checkout.draft;
    final isDelivery = draft.deliveryMethod == DeliveryMethod.delivery;
    final error =
        checkout.backendError ?? checkoutErrorText(context, checkout.error);

    if (state.isEmpty) {
      return CheckoutScaffold(
        title: l.checkoutTitle,
        children: [
          const SizedBox(height: 80),
          const Icon(
            Icons.shopping_bag_outlined,
            size: 64,
            color: AppColors.herb,
          ),
          const SizedBox(height: 20),
          Text(l.checkoutEmptyBody, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => context.goNamed(AppRoutes.cart),
            child: Text(l.checkoutViewCart),
          ),
        ],
      );
    }

    return CheckoutScaffold(
      title: l.checkoutTitle,
      profileAction: true,
      busy: checkout.isSubmitting,
      footer: CheckoutAction(
        key: const Key('checkout-submit'),
        label: checkout.isSubmitting
            ? l.checkoutProcessing
            : draft.paymentMethod == CheckoutPaymentMethod.card
            ? l.checkoutContinueCard
            : l.checkoutPlaceOrder,
        amountCents: checkout.quote.totalCents,
        busy: checkout.isSubmitting,
        onPressed: checkout.isAvailable ? _continue : null,
      ),
      children: [
        if (checkout.isSimulated) ...[
          CheckoutNotice(
            title: l.mockCheckoutTitle,
            message: l.mockCheckoutBody,
          ),
          const SizedBox(height: 20),
        ],
        if (!checkout.isAvailable) ...[
          CheckoutNotice(message: l.checkoutUnavailable, warning: true),
          const SizedBox(height: 20),
        ],
        CheckoutHeading(
          l.checkoutDeliveryMethod,
          trailing: CheckoutBadge(
            l.checkoutFreshKitchen,
            icon: Icons.soup_kitchen_outlined,
          ),
        ),
        _DeliverySelector(
          selected: draft.deliveryMethod,
          onChanged: (value) => checkout.update(deliveryMethod: value),
        ),
        const SizedBox(height: 12),
        if (isDelivery)
          CheckoutCard(
            key: const Key('checkout-address-card'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.mint,
                  child: Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.checkoutDeliveryAddress,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        draft.address?.street ?? l.checkoutAddAddress,
                        style: const TextStyle(fontSize: 13, height: 1.6),
                      ),
                      if (draft.address?.details.isNotEmpty ?? false) ...[
                        const SizedBox(height: 5),
                        Text(
                          draft.address!.details,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: AppColors.outline,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 1,
                  child: TextButton(
                    key: const Key('checkout-edit-address'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(48, 48),
                      textStyle: checkoutButtonStyle(context),
                    ),
                    onPressed: () async {
                      final address =
                          await showModalBottomSheet<CheckoutAddress>(
                            context: context,
                            isScrollControlled: true,
                            useSafeArea: true,
                            showDragHandle: true,
                            backgroundColor: AppColors.background,
                            builder: (_) =>
                                _AddressEditor(address: draft.address),
                          );
                      if (address != null && mounted) {
                        checkout.update(address: address);
                      }
                    },
                    child: Text(
                      draft.address == null
                          ? l.checkoutAddAddress
                          : l.cartChange,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          CheckoutNotice(
            message: l.checkoutPickupNote,
            icon: Icons.storefront_outlined,
          ),
        const SizedBox(height: 10),
        CheckoutCard(
          color: AppColors.surfaceLow,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.storefront_outlined,
                color: AppColors.herb,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${l.checkoutKitchenAddress}: ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: state.vendor!.address),
                    ],
                  ),
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        CheckoutHeading(l.checkoutPreparation),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _TimeChip(
                label: l.checkoutAsap,
                selected: draft.scheduledFor == null,
                icon: Icons.bolt,
                onPressed: () => checkout.update(asSoonAsPossible: true),
              ),
              for (final slot in _slots) ...[
                const SizedBox(width: 8),
                _TimeChip(
                  label:
                      (DateUtils.isSameDay(slot, DateTime.now())
                              ? DateFormat.jm(l.localeName)
                              : DateFormat.MMMd(l.localeName).add_jm())
                          .format(slot),
                  selected: draft.scheduledFor == slot,
                  onPressed: () => checkout.update(scheduledFor: slot),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.schedule, size: 16, color: AppColors.herb),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                l.checkoutCutoff(state.vendor!.cutoffTime),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        CheckoutHeading(l.checkoutPaymentMethod),
        _PaymentOption(
          key: const Key('checkout-payment-cash'),
          title: isDelivery ? l.checkoutCash : l.checkoutCashPickup,
          subtitle: l.checkoutCashDescription,
          icon: Icons.payments_outlined,
          selected: draft.paymentMethod == CheckoutPaymentMethod.cash,
          onPressed: () =>
              checkout.update(paymentMethod: CheckoutPaymentMethod.cash),
        ),
        const SizedBox(height: 10),
        _PaymentOption(
          key: const Key('checkout-payment-card'),
          title: l.checkoutCard,
          subtitle: l.checkoutCardDescription,
          icon: Icons.credit_card,
          badge: l.checkoutTestBadge,
          selected: draft.paymentMethod == CheckoutPaymentMethod.card,
          onPressed: () =>
              checkout.update(paymentMethod: CheckoutPaymentMethod.card),
        ),
        const SizedBox(height: 26),
        const _CheckoutSummary(),
        if (error != null) ...[
          const SizedBox(height: 16),
          CheckoutNotice(
            key: const Key('checkout-error'),
            message: error,
            warning: true,
          ),
        ],
      ],
    );
  }
}

class _DeliverySelector extends StatelessWidget {
  const _DeliverySelector({required this.selected, required this.onChanged});
  final DeliveryMethod selected;
  final ValueChanged<DeliveryMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Row(
          children: [
            for (final method in DeliveryMethod.values)
              Expanded(
                child: Semantics(
                  selected: method == selected,
                  button: true,
                  child: Material(
                    color: method == selected
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      key: ValueKey('checkout-delivery-${method.name}'),
                      onTap: () => onChanged(method),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 13,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 7,
                          runSpacing: 4,
                          children: [
                            Icon(
                              method == DeliveryMethod.pickup
                                  ? Icons.storefront_outlined
                                  : Icons.moped,
                              size: 18,
                              color: method == selected
                                  ? Colors.white
                                  : AppColors.onSurface,
                            ),
                            Text(
                              method == DeliveryMethod.pickup
                                  ? l.checkoutPickup
                                  : l.checkoutCookDelivers,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: method == selected
                                    ? Colors.white
                                    : AppColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: selected ? Colors.white : AppColors.onSurface,
        ),
      ),
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : AppColors.primary,
            ),
      selected: selected,
      onSelected: (_) => onPressed(),
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: const StadiumBorder(side: BorderSide(color: Colors.transparent)),
    ),
  );
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onPressed,
    this.badge,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;
  final String? badge;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? AppColors.mint : Colors.transparent),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: selected
                    ? AppColors.mint
                    : AppColors.surfaceLow,
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? AppColors.primary : AppColors.outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (badge != null) CheckoutBadge(badge!),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? AppColors.primary : AppColors.outlineVariant,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CheckoutSummary extends StatelessWidget {
  const _CheckoutSummary();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartController>();
    final checkout = context.watch<CheckoutController>();
    final state = cart.state;
    final quote = checkout.quote;
    return CheckoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final title = Text(
                  l.cartSummary,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                );
                final kitchen = Text(
                  state.vendor!.kitchenName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                );
                if (MediaQuery.textScalerOf(context).scale(14) > 17 ||
                    constraints.maxWidth < 300) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const SizedBox(height: 6), kitchen],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: kitchen,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          for (final item in state.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${item.quantity}×',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    flex: 2,
                    child: Text(
                      l.localeName.startsWith('ar')
                          ? item.dish.titleAr
                          : item.dish.titleEn,
                      style: const TextStyle(fontSize: 13, height: 1.5),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    fit: FlexFit.tight,
                    child: Text(
                      checkoutMoney(context, item.totalCents),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(color: AppColors.surface, height: 18),
          CheckoutAmountRow(l.cartSubtotal, quote.subtotalCents),
          CheckoutAmountRow(
            l.cartDelivery,
            quote.deliveryFeeCents,
            labelTrailing: IconButton(
              tooltip: l.checkoutDeliveryFeeNote,
              iconSize: 16,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l.checkoutDeliveryFeeNote)),
              ),
              icon: const Icon(Icons.info_outline, color: AppColors.outline),
            ),
          ),
          if (state.promoCode != null) ...[
            CheckoutAmountRow(
              l.cartDiscount(state.promoCode!),
              quote.discountCents,
              discount: true,
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () => _editPromo(context),
                  style: TextButton.styleFrom(
                    textStyle: checkoutButtonStyle(context),
                  ),
                  child: Text(l.cartChange),
                ),
                IconButton(
                  tooltip: l.cartRemovePromo,
                  onPressed: cart.removePromo,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ] else
            TextButton.icon(
              key: const Key('checkout-add-promo'),
              style: TextButton.styleFrom(
                textStyle: checkoutButtonStyle(context),
              ),
              onPressed: () => _editPromo(context),
              icon: const Icon(Icons.local_offer_outlined, size: 18),
              label: Text(l.checkoutPromo),
            ),
          const Divider(color: AppColors.surface, height: 24),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 6,
              children: [
                Text(
                  l.checkoutTotal,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  checkoutMoney(context, quote.totalCents),
                  key: const Key('checkout-total'),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              l.checkoutFeesNote,
              style: const TextStyle(fontSize: 11, color: AppColors.outline),
            ),
          ),
          const SizedBox(height: 20),
          CheckoutNotice(
            message: l.checkoutCookConfirms,
            icon: Icons.verified_user_outlined,
          ),
        ],
      ),
    );
  }

  Future<void> _editPromo(BuildContext context) async {
    final cart = context.read<CartController>();
    await showDialog<void>(
      context: context,
      builder: (_) => _PromoEditor(cart: cart),
    );
  }
}

class _PromoEditor extends StatefulWidget {
  const _PromoEditor({required this.cart});
  final CartController cart;
  @override
  State<_PromoEditor> createState() => _PromoEditorState();
}

class _PromoEditorState extends State<_PromoEditor> {
  late final _input = TextEditingController(text: widget.cart.state.promoCode);
  bool _busy = false;
  ApplyPromoResult? _result;

  Future<void> _apply() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await widget.cart.applyPromo(_input.text);
    if (!mounted) return;
    if (result == ApplyPromoResult.applied) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _result = result;
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.cartPromoTitle),
      content: TextField(
        controller: _input,
        autofocus: true,
        key: const Key('checkout-promo-input'),
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(
          hintText: l.cartPromoHint,
          errorMaxLines: 3,
          errorText: _result == null
              ? null
              : _result == ApplyPromoResult.invalid
              ? l.cartPromoInvalid
              : l.cartPromoUnavailable,
        ),
        onSubmitted: (_) => _apply(),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l.checkoutCancel),
        ),
        TextButton(onPressed: _busy ? null : _apply, child: Text(l.cartApply)),
      ],
    );
  }
}

class _AddressEditor extends StatefulWidget {
  const _AddressEditor({this.address});
  final CheckoutAddress? address;
  @override
  State<_AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<_AddressEditor> {
  final _form = GlobalKey<FormState>();
  late final _street = TextEditingController(text: widget.address?.street);
  late final _details = TextEditingController(text: widget.address?.details);

  @override
  void dispose() {
    _street.dispose();
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckoutHeading(l.checkoutDeliveryAddress),
              TextFormField(
                key: const Key('checkout-address-street'),
                controller: _street,
                decoration: InputDecoration(labelText: l.checkoutAddressHint),
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => (value?.trim().length ?? 0) < 6
                    ? l.checkoutAddressInvalid
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('checkout-address-details'),
                controller: _details,
                decoration: InputDecoration(
                  labelText: l.checkoutAddressDetails,
                ),
                minLines: 1,
                maxLines: 3,
              ),
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('checkout-save-address'),
                style: FilledButton.styleFrom(
                  textStyle: checkoutButtonStyle(context),
                ),
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.pop(
                      context,
                      CheckoutAddress(
                        street: _street.text.trim(),
                        details: _details.text.trim(),
                      ),
                    );
                  }
                },
                child: Text(l.checkoutSaveAddress),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
