import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../checkout_controller.dart';

String checkoutMoney(BuildContext context, int cents) {
  final l = AppLocalizations.of(context);
  return '${NumberFormat('0.##', l.localeName).format(cents / 100)} ${l.cartCurrency}';
}

TextStyle? checkoutButtonStyle(BuildContext context) =>
    Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontSize: 15, fontWeight: FontWeight.w600);

String? checkoutErrorText(BuildContext context, CheckoutError? error) {
  final l = AppLocalizations.of(context);
  return switch (error) {
    CheckoutError.addressRequired => l.checkoutAddressRequired,
    CheckoutError.unavailable => l.checkoutUnavailable,
    CheckoutError.paymentDeclined => l.checkoutPaymentFailedBody,
    CheckoutError.saveFailed => l.checkoutSaveFailed,
    CheckoutError.cardUnavailable => l.cardPrepareFailed,
    CheckoutError.paymentPending => l.cardConfirmationPending,
    CheckoutError.paymentReview => l.cardPaymentReview,
    null => null,
  };
}

class CheckoutScaffold extends StatelessWidget {
  const CheckoutScaffold({
    super.key,
    required this.title,
    required this.children,
    this.footer,
    this.pinnedHeader,
    this.busy = false,
    this.showBack = true,
    this.showHeader = true,
    this.profileAction = false,
  });

  final String title;
  final List<Widget> children;
  final Widget? footer;
  final Widget? pinnedHeader;
  final bool busy;
  final bool showBack;
  final bool showHeader;
  final bool profileAction;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: !showHeader
          ? null
          : AppBar(
              toolbarHeight: 64,
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              leading: showBack
                  ? BackButton(
                      onPressed: busy
                          ? null
                          : () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.goNamed(AppRoutes.cart);
                              }
                            },
                    )
                  : null,
              titleSpacing: showBack ? 0 : 16,
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: IconButton(
                    tooltip: profileAction
                        ? AppLocalizations.of(context).profileTooltip
                        : AppLocalizations.of(context).settingsTooltip,
                    onPressed: busy
                        ? null
                        : () => context.pushNamed(
                            profileAction
                                ? AppRoutes.profile
                                : AppRoutes.settings,
                          ),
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
      body: SafeArea(
        top: !showHeader,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                ?pinnedHeader,
                Expanded(
                  child: AbsorbPointer(
                    absorbing: busy,
                    child: ListView(
                      key: const PageStorageKey('checkout-content'),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      children: children,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: footer == null
          ? null
          : SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: footer,
                  ),
                ),
              ),
            ),
    ),
  );
}

class CheckoutCard extends StatelessWidget {
  const CheckoutCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x06000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}

class CheckoutNotice extends StatelessWidget {
  const CheckoutNotice({
    super.key,
    required this.message,
    this.title,
    this.warning = false,
    this.isError = false,
    this.icon = Icons.info_outline,
  });
  final String message;
  final String? title;
  final bool warning;
  final bool isError;
  final IconData icon;

  @override
  Widget build(BuildContext context) => CheckoutCard(
    color: isError
        ? AppColors.errorContainer
        : warning
        ? const Color(0xFFFFF0CA)
        : AppColors.surface,
    padding: const EdgeInsets.all(14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 21,
          color: isError
              ? AppColors.error
              : warning
              ? const Color(0xFF805000)
              : AppColors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(
                  title!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Text(message, style: const TextStyle(fontSize: 12, height: 1.5)),
            ],
          ),
        ),
      ],
    ),
  );
}

class CheckoutHeading extends StatelessWidget {
  const CheckoutHeading(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

class CheckoutBadge extends StatelessWidget {
  const CheckoutBadge(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: AppColors.primary),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class CheckoutAction extends StatelessWidget {
  const CheckoutAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.amountCents,
    this.busy = false,
    this.icon = Icons.arrow_forward,
  });
  final String label;
  final VoidCallback? onPressed;
  final int? amountCents;
  final bool busy;
  final IconData icon;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      textStyle: checkoutButtonStyle(context),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    ),
    onPressed: busy ? null : onPressed,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            amountCents != null &&
            (constraints.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(15) > 18);
        final content = Row(
          children: [
            if (busy) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(child: Text(label)),
            if (amountCents != null && !stacked) ...[
              const SizedBox(width: 10),
              Text(
                checkoutMoney(context, amountCents!),
                textAlign: TextAlign.end,
              ),
            ],
            if (!busy) ...[const SizedBox(width: 10), Icon(icon, size: 20)],
          ],
        );
        if (!stacked) return content;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            content,
            const SizedBox(height: 6),
            Text(
              checkoutMoney(context, amountCents!),
              textAlign: TextAlign.end,
            ),
          ],
        );
      },
    ),
  );
}

class CheckoutAmountRow extends StatelessWidget {
  const CheckoutAmountRow(
    this.label,
    this.amountCents, {
    super.key,
    this.discount = false,
    this.labelTrailing,
  });
  final String label;
  final int amountCents;
  final bool discount;
  final Widget? labelTrailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: discount
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                ?labelTrailing,
              ],
            ),
          ),
          const SizedBox(width: 12),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * .45),
            child: Text(
              '${discount ? '−' : ''}${checkoutMoney(context, amountCents)}',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: discount ? AppColors.primary : AppColors.onSurface,
                fontWeight: discount ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
