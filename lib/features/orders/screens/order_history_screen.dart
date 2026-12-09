import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/orders/order_repository.dart';
import '../../../core/reviews/review_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendors/vendor_repository.dart';
import '../../auth/auth_controller.dart';
import '../../cart/cart_controller.dart';
import '../../reviews/review_highlights.dart';
import '../order_history_controller.dart';
import '../order_reorder.dart';
import '../widgets/cook_order_widgets.dart';
import '../widgets/order_history_labels.dart';
import '../widgets/stitch_business_widgets.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().session.user;
    if (user?.role != UserRole.customer) {
      return _HistoryScaffold(
        child: Center(
          child: Text(AppLocalizations.of(context).trackingUnavailable),
        ),
      );
    }
    return ChangeNotifierProvider(
      key: ValueKey('history-${user!.uid}'),
      create: (context) => OrderHistoryController(
        repository: context.read<OrderRepository>(),
        customerId: user.uid,
      )..start(),
      child: const _HistoryView(),
    );
  }
}

class _HistoryScaffold extends StatelessWidget {
  const _HistoryScaffold({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: StitchBusinessHeader(
      title: orderHistoryTitle(context),
      customer: true,
    ),
    bottomNavigationBar: const StitchBusinessNavigation(
      customer: true,
      selected: AppRoutes.orderHistory,
    ),
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: child,
        ),
      ),
    ),
  );
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();
  @override
  Widget build(BuildContext context) {
    final labels = _HistoryLabels(context);
    final history = context.watch<OrderHistoryController>();
    return _HistoryScaffold(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: StitchSegmentedTabs<OrderHistoryTab>(
              selected: history.tab,
              onSelected: history.select,
              whiteSelection: true,
              items: [
                (
                  OrderHistoryTab.active,
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text(labels.active),
                      if (history.active.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.saffron,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${history.active.length}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6C4500),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Key('history-tab-active'),
                ),
                (
                  OrderHistoryTab.past,
                  Text(
                    '${labels.past}${history.tab == OrderHistoryTab.past ? ' •' : ''}',
                  ),
                  const Key('history-tab-past'),
                ),
              ],
            ),
          ),
          if (history.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: OrderFailureBanner(
                key: const Key('history-error'),
                message: labels.loadError,
                onRetry: history.start,
              ),
            ),
          Expanded(
            child: history.loading
                ? const Center(child: CircularProgressIndicator())
                : history.visible.isEmpty
                ? _HistoryEmpty(
                    message: history.error != null
                        ? labels.loadError
                        : history.tab == OrderHistoryTab.active
                        ? labels.noActive
                        : labels.noPast,
                    showBrowse: history.error == null,
                  )
                : ListView(
                    key: const Key('history-list'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    children: [
                      if (history.tab == OrderHistoryTab.past &&
                          history.active.isNotEmpty) ...[
                        _ActiveHint(order: history.active.first),
                        const SizedBox(height: 16),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 10,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              history.tab == OrderHistoryTab.past
                                  ? labels.recent
                                  : labels.active,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              labels.recorded(history.visible.length),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.outline,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (final order in history.visible)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _HistoryCard(
                            key: ValueKey(order.id),
                            order: order,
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

class _ActiveHint extends StatelessWidget {
  const _ActiveHint({required this.order});
  final Order order;
  @override
  Widget build(BuildContext context) {
    final labels = _HistoryLabels(context);
    final l = AppLocalizations.of(context);
    return Material(
      color: AppColors.surfaceLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.pushNamed(
          AppRoutes.orderTracking,
          pathParameters: {'orderId': order.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.mint,
                child: Icon(
                  Icons.soup_kitchen_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labels.cookingNow,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.items.map((i) => i.name).join(', ')} · ${orderStatusLabel(l, order.status)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: AppColors.outline,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatefulWidget {
  const _HistoryCard({super.key, required this.order});
  final Order order;
  @override
  State<_HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<_HistoryCard> {
  late final Future<(Vendor?, Dish?)> metadata = _load();
  Future<(Vendor?, Dish?)> _load() async {
    Vendor? vendor;
    Dish? dish;
    final vendors = context.read<VendorRepository?>();
    final dishes = context.read<DishRepository?>();
    try {
      vendor = await vendors?.get(widget.order.vendorId);
    } catch (_) {
      /* historical snapshots remain readable */
    }
    try {
      if (widget.order.items.isNotEmpty) {
        dish = await dishes?.get(widget.order.items.first.dishId);
      }
    } catch (_) {
      /* a removed dish has no current image */
    }
    return (vendor, dish);
  }

  Future<void> _reorder() async {
    final labels = _HistoryLabels(context);
    final history = context.read<OrderHistoryController>();
    final cart = context.read<CartController?>();
    final dishes = context.read<DishRepository?>();
    final vendors = context.read<VendorRepository?>();
    if (cart == null ||
        dishes == null ||
        vendors == null ||
        !history.beginReorder(widget.order.id)) {
      return;
    }
    final expectedCart = cart.state;
    final customerId = widget.order.customerId;
    void message(String text) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
      }
    }

    try {
      final prepared = await prepareReorder(widget.order, dishes, vendors);
      if (!mounted ||
          context.read<AuthController>().session.user?.uid != customerId) {
        return;
      }
      if (prepared == null) {
        message(labels.unavailable);
        return;
      }
      if (cart.customerId != customerId ||
          !identical(cart.state, expectedCart)) {
        message(labels.changed);
        return;
      }
      if (!expectedCart.isEmpty) {
        final approved = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(labels.replaceTitle),
            content: Text(labels.replaceBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(labels.keepCart),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(labels.replace),
              ),
            ],
          ),
        );
        if (!mounted ||
            approved != true ||
            context.read<AuthController>().session.user?.uid != customerId) {
          return;
        }
      }
      final result = await applyReorder(
        prepared,
        cart,
        customerId,
        expectedCart,
      );
      if (!mounted ||
          context.read<AuthController>().session.user?.uid != customerId) {
        return;
      }
      if (result == ReorderResult.added) {
        context.pushNamed(AppRoutes.cart);
      } else {
        message(
          result == ReorderResult.changed
              ? labels.changed
              : result == ReorderResult.saveFailed
              ? labels.saveFailed
              : labels.unavailable,
        );
      }
    } catch (_) {
      message(labels.unavailable);
    } finally {
      history.finishReorder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final l = AppLocalizations.of(context);
    final labels = _HistoryLabels(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    final history = context.watch<OrderHistoryController>();
    final cancelled =
        order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.rejected;
    final canReorder =
        context.read<CartController?>() != null &&
        context.read<DishRepository?>() != null;
    return OrderPanel(
      key: Key('history-order-${order.id}'),
      child: FutureBuilder<(Vendor?, Dish?)>(
        future: metadata,
        builder: (context, snapshot) {
          final vendor = snapshot.data?.$1;
          final dish = snapshot.data?.$2;
          final name = vendor?.kitchenName ?? l.trackingKitchen;
          final status = _HistoryStatus(order.status);
          final heading = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.surface,
                child: Text(
                  name
                      .trim()
                      .split(RegExp(r'\s+'))
                      .take(2)
                      .map(
                        (p) =>
                            p.isEmpty ? '' : String.fromCharCode(p.runes.first),
                      )
                      .join(),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (vendor?.isVerified == true &&
                            vendor?.verificationStatus ==
                                VerificationStatus.verified)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Text(
                              l.homeVerified,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${DateFormat.MMMd(Localizations.localeOf(context).languageCode).add_jm().format(order.createdAt.toLocal())} · ${l.cookOrderNumber(orderReference(order.id))}',
                      maxLines: large ? null : 1,
                      overflow: large ? null : TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              if (!large) ...[const SizedBox(width: 8), status],
            ],
          );
          final payment = order.paymentMethod == 'card'
              ? l.trackingPaidOnline
              : l.trackingCash;
          final total = Text(
            orderMoney(context, order.total),
            style: TextStyle(
              fontSize: 16,
              color: cancelled ? AppColors.outline : AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              if (large) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: status,
                ),
              ],
              const SizedBox(height: 14),
              Material(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  key: Key('history-details-${order.id}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => context.pushNamed(
                    AppRoutes.orderTracking,
                    pathParameters: {'orderId': order.id},
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _DishPhoto(url: dish?.photoUrl),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.items
                                    .map((i) => '${i.quantity} × ${i.name}')
                                    .join(', '),
                                maxLines: large ? null : 1,
                                overflow: large ? null : TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                payment,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.outline,
                                ),
                              ),
                              if (large) ...[const SizedBox(height: 6), total],
                            ],
                          ),
                        ),
                        if (!large) ...[const SizedBox(width: 10), total],
                      ],
                    ),
                  ),
                ),
              ),
              if (cancelled) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 18,
                        color: AppColors.outline,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          order.status == OrderStatus.rejected
                              ? l.trackingRejectedHint
                              : l.trackingCancelledHint,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (order.status == OrderStatus.delivered ||
                  order.status == OrderStatus.rated) ...[
                const SizedBox(height: 12),
                _HistoryRating(
                  key: ValueKey('history-rating-${order.id}'),
                  order: order,
                  kitchenName: name,
                ),
              ],
              if (!cancelled) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  key: Key('history-reorder-${order.id}'),
                  onPressed: canReorder && history.reorderingOrder == null
                      ? _reorder
                      : null,
                  icon: history.reorderingOrder == order.id
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.replay, size: 19),
              label: Text(labels.reorder, style: TextStyle(fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily ?? 'Roboto')),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DishPhoto extends StatelessWidget {
  const _DishPhoto({this.url});
  final String? url;
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.surface,
      child: const Icon(
        Icons.restaurant_outlined,
        color: AppColors.primary,
        size: 24,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: SizedBox(
        width: 54,
        height: 54,
        child: url?.startsWith('http') == true
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : url?.startsWith('assets/') == true
            ? Image.asset(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}

class _HistoryStatus extends StatelessWidget {
  const _HistoryStatus(this.status);
  final OrderStatus status;
  @override
  Widget build(BuildContext context) {
    final cancelled =
        status == OrderStatus.cancelled || status == OrderStatus.rejected;
    final completed =
        status == OrderStatus.delivered || status == OrderStatus.rated;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cancelled
            ? AppColors.errorContainer
            : completed
            ? AppColors.primary
            : const Color(0xFFFFE6B8),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        orderStatusLabel(AppLocalizations.of(context), status),
        style: TextStyle(
          color: cancelled
              ? AppColors.error
              : completed
              ? Colors.white
              : const Color(0xFF795000),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HistoryRating extends StatefulWidget {
  const _HistoryRating({
    super.key,
    required this.order,
    required this.kitchenName,
  });
  final Order order;
  final String kitchenName;
  @override
  State<_HistoryRating> createState() => _HistoryRatingState();
}

class _HistoryRatingState extends State<_HistoryRating> {
  late Future<Review?> review = _load();
  Future<Review?> _load() async {
    try {
      final repo = context.read<ReviewRepository?>();
      return repo == null ? null : await findOrderReview(repo, widget.order);
    } catch (_) {
      return null;
    }
  }

  Future<void> _open() async {
    await context.pushNamed(
      AppRoutes.rateOrder,
      pathParameters: {'orderId': widget.order.id},
    );
    if (mounted) setState(() => review = _load());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = _HistoryLabels(context);
    return FutureBuilder<Review?>(
      future: review,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final rated =
            snapshot.data != null || widget.order.status == OrderStatus.rated;
        if (rated) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: Material(
              key: const Key('rate-order-done'),
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(30),
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: _open,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 5,
                    children: [
                      const Icon(
                        Icons.star,
                        color: Color(0xFF835400),
                        size: 15,
                      ),
                      if (snapshot.data != null)
                        Text(
                          '${snapshot.data!.rating}.0',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      Text(
                        l.rateYouRated,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return Material(
          key: const Key('rate-order-entry'),
          color: const Color(0xFFFFDDB5),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: _open,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(
                    Icons.star_outline,
                    size: 20,
                    color: Color(0xFF835400),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          labels.rateKitchen(widget.kitchenName),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2A1800),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          labels.shareReview,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF643F00),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 20,
                    color: Color(0xFF835400),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({required this.message, required this.showBrowse});
  final String message;
  final bool showBrowse;
  @override
  Widget build(BuildContext context) {
    final labels = _HistoryLabels(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: OrderPanel(
        key: const Key('history-empty'),
        child: Column(
          children: [
            const SizedBox(height: 24),
            const CircleAvatar(
              radius: 56,
              backgroundColor: AppColors.surfaceLow,
              child: CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.mint,
                child: Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.primary,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
            ),
            if (showBrowse) ...[
              const SizedBox(height: 12),
              Text(
                labels.emptyDetail,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.outline,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.goNamed(AppRoutes.customerHome),
                icon: const Icon(Icons.storefront_outlined),
                label: Text(AppLocalizations.of(context).trackingFindCooks),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _HistoryLabels {
  _HistoryLabels(BuildContext context)
    : ar = Localizations.localeOf(context).languageCode == 'ar';
  final bool ar;
  String get active => ar ? 'الحالية' : 'Active';
  String get past => ar ? 'الطلبات السابقة' : 'Past orders';
  String get noPast => ar ? 'لا توجد طلبات سابقة بعد.' : 'No past orders yet.';
  String get noActive => ar ? 'لا توجد طلبات حالية.' : 'No active orders.';
  String get recent => ar ? 'الطلبات الأخيرة' : 'Recent orders';
  String recorded(int count) =>
      ar ? '$count طلبات مسجّلة' : '$count ${count == 1 ? 'order' : 'orders'} recorded';
  String get cookingNow => ar ? 'طلبك قيد التنفيذ' : 'Cooking right now';
  String get emptyDetail => ar
      ? 'اكتشف وجبات مصرية بيتيّة من مطابخ موثوقة في منطقتك.'
      : 'Discover wholesome home-cooked Egyptian meals from verified neighborhood cooks.';
  String get loadError => ar
      ? 'تعذر تحميل سجل الطلبات. حاول مرة أخرى.'
      : 'Could not load your order history. Please try again.';
  String get reorder => ar ? 'اطلب مرة أخرى' : 'Reorder';
  String rateKitchen(String name) => ar ? 'قيّم مطبخ $name' : 'Rate $name';
  String get shareReview =>
      ar ? 'شارك رأيك مع جيرانك' : 'Share your taste review with neighbors';
  String get replaceTitle => ar ? 'استبدال السلة؟' : 'Replace your cart?';
  String get replaceBody => ar
      ? 'سيتم استبدال عناصر سلتك بهذا الطلب، باستخدام أسعار القائمة الحالية.'
      : 'Your current cart will be replaced with this order using current menu prices.';
  String get keepCart => ar ? 'احتفظ بالسلة' : 'Keep cart';
  String get replace => ar ? 'استبدال وإعادة الطلب' : 'Replace and reorder';
  String get unavailable => ar
      ? 'أحد الأطباق أو المطبخ غير متاح الآن. لم نتمكن من إعادة الطلب.'
      : 'A dish or kitchen is unavailable. This order could not be added.';
  String get changed => ar
      ? 'تغير الحساب أو السلة. حاول مرة أخرى.'
      : 'Your account or cart changed. Please try again.';
  String get saveFailed => ar
      ? 'تعذّر حفظ السلة. افتح السلة وأعد المحاولة.'
      : 'Could not save your cart. Open the cart and retry.';
}
