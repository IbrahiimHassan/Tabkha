import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/dish.dart';
import '../../../core/models/vendor.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../cart_controller.dart';
import '../cart_state.dart';

String _money(BuildContext context, int cents) {
  final l = AppLocalizations.of(context);
  return '${NumberFormat('0.##', l.localeName).format(cents / 100)} ${l.cartCurrency}';
}

TextStyle? _buttonText(BuildContext context, {double size = 14}) =>
    Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontSize: size, fontWeight: FontWeight.w600);

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartController>();
    final state = cart.state;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64,
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(AppRoutes.customerHome);
            }
          },
        ),
        titleSpacing: 0,
        title: Text(
          l.cartTitle,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: IconButton(
              tooltip: l.settingsTooltip,
              onPressed: () => context.pushNamed(AppRoutes.settings),
              icon: const CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.person_outline,
                  size: 21,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: cart.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    if (cart.hasStorageError) ...[
                      _CartCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.cartStorageError),
                            TextButton(
                              onPressed: cart.retrySave,
                              child: Text(l.cartRetry),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (state.isEmpty)
                      const _EmptyCart()
                    else ...[
                      _KitchenCard(vendor: state.vendor!),
                      const SizedBox(height: 16),
                      for (final item in state.items) ...[
                        _CartItemRow(key: ValueKey(item.dish.id), item: item),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Icon(
                            Icons.swipe,
                            size: 15,
                            color: AppColors.outline,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              l.cartSwipeHint,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _PromoSection(),
                      const SizedBox(height: 16),
                      _OrderSummary(state: state),
                    ],
                  ],
                ),
              ),
            ),
      bottomNavigationBar: state.isEmpty || cart.isLoading
          ? null
          : SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: FilledButton(
                      key: const Key('cart-checkout'),
                      style: FilledButton.styleFrom(
                        textStyle: _buttonText(context, size: 16),
                      ),
                      onPressed: () => context.pushNamed(AppRoutes.checkout),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                l.cartContinue,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _CartCard extends StatelessWidget {
  const _CartCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 3,
          offset: Offset(0, 1),
        ),
      ],
    ),
    child: child,
  );
}

class _KitchenCard extends StatelessWidget {
  const _KitchenCard({required this.vendor});
  final Vendor vendor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _CartCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.mint,
                child: Icon(
                  Icons.soup_kitchen_outlined,
                  color: AppColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          vendor.kitchenName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (vendor.isVerified)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_outlined,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  l.cartVerified,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      vendor.address,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.storefront_outlined,
                color: AppColors.outlineVariant,
                size: 21,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    l.cartOneCook,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: AppColors.onSurfaceVariant,
                    ),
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

class _CartItemRow extends StatelessWidget {
  const _CartItemRow({super.key, required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.read<CartController>();
    final arabic = l.localeName == 'ar';
    final name = arabic && item.dish.titleAr.isNotEmpty
        ? item.dish.titleAr
        : item.dish.titleEn;
    final description = arabic ? item.dish.descAr : item.dish.descEn;
    final remove = l.cartRemoveItem(name);
    final fallback = Container(
      color: AppColors.surface,
      child: const Icon(Icons.ramen_dining, color: AppColors.herb, size: 30),
    );
    final photo = item.dish.photoUrl;
    final image = photo == null
        ? fallback
        : photo.startsWith('assets/')
        ? Image.asset(
            photo,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          )
        : Image.network(
            photo,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          );
    final details = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 60,
            height: 64,
            child: ExcludeSemantics(child: image),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (description.isNotEmpty)
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 3),
              Text(
                _money(context, item.unitPriceCents),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final stepper = Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QuantityButton(
            key: ValueKey('cart-decrease-${item.dish.id}'),
            label: item.quantity == 1 ? remove : l.cartDecrease(name),
            icon: Icons.remove,
            onPressed: () => cart.setQuantity(item.dish.id, item.quantity - 1),
          ),
          Semantics(
            label: l.cartQuantity(item.quantity),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '${item.quantity}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          _QuantityButton(
            key: ValueKey('cart-increase-${item.dish.id}'),
            label: l.cartIncrease(name),
            icon: Icons.add,
            onPressed: item.quantity < 99
                ? () => cart.setQuantity(item.dish.id, item.quantity + 1)
                : null,
          ),
        ],
      ),
    );
    return Dismissible(
      key: ValueKey('dismiss-${item.dish.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => cart.setQuantity(item.dish.id, 0),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Semantics(
          label: remove,
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
      ),
      child: _CartCard(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (MediaQuery.textScalerOf(context).scale(1) > 1.15 ||
                constraints.maxWidth < 290) {
              return Column(
                children: [
                  details,
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: stepper,
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: details),
                const SizedBox(width: 8),
                stepper,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 19),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      disabledBackgroundColor: AppColors.surface,
      padding: EdgeInsets.zero,
      minimumSize: const Size(36, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    constraints: const BoxConstraints(minWidth: 36, minHeight: 40),
  );
}

class _PromoSection extends StatefulWidget {
  const _PromoSection();
  @override
  State<_PromoSection> createState() => _PromoSectionState();
}

class _PromoSectionState extends State<_PromoSection> {
  final _input = TextEditingController();
  bool _editing = false;
  bool _busy = false;
  ApplyPromoResult? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<CartController>().applyPromo(_input.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _editing = result != ApplyPromoResult.applied;
      _error = result == ApplyPromoResult.applied ? null : result;
    });
    if (result == ApplyPromoResult.applied) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartController>();
    final state = cart.state;
    final applied = state.promoCode != null && !_editing;
    return _CartCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l.cartPromoTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (state.promoCode != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    l.cartPromoApplied(state.promoCode!, state.promoPercent),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.15;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: stacked
                        ? constraints.maxWidth
                        : constraints.maxWidth - 96,
                    child: applied
                        ? Container(
                            constraints: const BoxConstraints(minHeight: 50),
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                              end: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.promoCode!,
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: l.cartRemovePromo,
                                  onPressed: () {
                                    cart.removePromo();
                                    _input.clear();
                                    setState(() => _error = null);
                                  },
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                              ],
                            ),
                          )
                        : TextField(
                            key: const Key('cart-promo-input'),
                            controller: _input,
                            enabled: !_busy,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_busy) _apply();
                            },
                            onChanged: (_) => setState(() => _error = null),
                            decoration: InputDecoration(
                              hintText: l.cartPromoHint,
                              fillColor: AppColors.surfaceLow,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                  TextButton(
                    key: const Key('cart-promo-action'),
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      minimumSize: const Size(72, 50),
                      fixedSize: const Size(88, 50),
                      textStyle: _buttonText(context),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _busy
                        ? null
                        : applied
                        ? () {
                            _input.text = state.promoCode!;
                            setState(() => _editing = true);
                          }
                        : _apply,
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(applied ? l.cartChange : l.cartApply),
                  ),
                ],
              );
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error == ApplyPromoResult.invalid
                  ? l.cartPromoInvalid
                  : l.cartPromoUnavailable,
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.state});
  final CartState state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget line(
      String label,
      String value, {
      Color color = AppColors.onSurfaceVariant,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14, color: color)),
          ),
          const SizedBox(width: 12),
          Text(value, style: TextStyle(fontSize: 14, color: color)),
        ],
      ),
    );
    return _CartCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.cartSummary,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          line(l.cartSubtotal, _money(context, state.subtotalCents)),
          if (state.promoCode != null)
            line(
              l.cartDiscount(state.promoCode!),
              '-${_money(context, state.discountCents)}',
              color: AppColors.primary,
            ),
          line(l.cartDelivery, l.cartFree),
          const Divider(height: 24, color: AppColors.surface),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  l.cartTotal,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _money(context, state.totalCents),
                  key: const Key('cart-total'),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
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

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: _CartCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 8),
            const CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.surface,
              child: Icon(
                Icons.ramen_dining,
                color: AppColors.primary,
                size: 44,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l.cartEmptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              l.cartEmptyBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            TextButton.icon(
              style: TextButton.styleFrom(
                textStyle: _buttonText(context),
                backgroundColor: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => context.goNamed(AppRoutes.customerHome),
              icon: const Icon(Icons.explore_outlined, size: 20),
              label: Text(l.cartBrowseCooks),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Entry point for dish-details screens: replacing another cook's cart requires confirmation.
Future<AddToCartResult> addDishToCart(
  BuildContext context,
  Dish dish,
  Vendor vendor,
) async {
  final cart = context.read<CartController>();
  final customerId = cart.customerId;
  final result = await cart.addDish(dish, vendor);
  if (result != AddToCartResult.differentCook || !context.mounted) {
    return result;
  }
  final l = AppLocalizations.of(context);
  final replace = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      icon: const Align(
        alignment: AlignmentDirectional.centerStart,
        child: CircleAvatar(
          backgroundColor: Color(0xFFFFDDB5),
          child: Icon(Icons.swap_horiz, color: Color(0xFF643F00)),
        ),
      ),
      title: Text(l.cartStartNewTitle),
      content: Text(l.cartStartNewBody(cart.state.vendor!.kitchenName)),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              style: FilledButton.styleFrom(textStyle: _buttonText(context)),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.cartStartNew),
            ),
            const SizedBox(height: 6),
            TextButton(
              style: TextButton.styleFrom(
                textStyle: _buttonText(context),
                backgroundColor: AppColors.surface,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cartKeepCurrent),
            ),
          ],
        ),
      ],
    ),
  );
  if (replace != true) return AddToCartResult.differentCook;
  if (!context.mounted || customerId != cart.customerId) {
    return AddToCartResult.unavailable;
  }
  return cart.addDish(dish, vendor, replace: true);
}
