import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/ledger/ledger_repository.dart';
import '../../../core/models/enums.dart';
import '../../../core/models/ledger_entry.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../orders/widgets/cook_order_widgets.dart';
import '../../orders/widgets/stitch_business_widgets.dart';
import '../earnings_controller.dart';
import '../earnings_labels.dart';

class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthController>().session;
    if (session.user?.role != UserRole.cook ||
        session.vendor?.isVerified != true ||
        session.vendor?.verificationStatus != VerificationStatus.verified) {
      final labels = EarningsLabels(context);
      return Scaffold(
        appBar: AppBar(title: Text(labels.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(labels.unavailable),
          ),
        ),
      );
    }
    return ChangeNotifierProvider(
      key: ValueKey('earnings-${session.user!.uid}'),
      create: (context) =>
          EarningsController(
              repository: context.read<LedgerRepository>(),
              vendorId: session.user!.uid,
            )
            ..selectPeriod(EarningsPeriod.week)
            ..start(),
      child: const _EarningsView(),
    );
  }
}

class _EarningsView extends StatelessWidget {
  const _EarningsView();
  @override
  Widget build(BuildContext context) {
    final labels = EarningsLabels(context);
    final ar = labels.ar;
    final controller = context.watch<EarningsController>();
    final session = context.watch<AuthController>().session;
    final entries = controller.entries;
    return Scaffold(
      appBar: StitchBusinessHeader(
        title: labels.title,
        subtitle: session.vendor?.kitchenName,
      ),
      bottomNavigationBar: const StitchBusinessNavigation(
        selected: AppRoutes.earnings,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            key: const Key('earnings-list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              StitchSegmentedTabs<EarningsPeriod>(
                selected: controller.period,
                onSelected: controller.selectPeriod,
                items: [
                  for (final period in EarningsPeriod.values)
                    (
                      period,
                      Text(switch (period) {
                        EarningsPeriod.week => ar ? 'أسبوع' : 'Week',
                        EarningsPeriod.month => ar ? 'شهر' : 'Month',
                        EarningsPeriod.all => ar ? 'الكل' : 'All',
                      }),
                      ValueKey('earnings-period-${period.name}'),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (controller.loading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (controller.error != null)
                OrderFailureBanner(
                  key: const Key('earnings-error'),
                  message: labels.error,
                  onRetry: controller.start,
                )
              else ...[
                _BalanceCard(controller: controller),
                const SizedBox(height: 18),
                _EarningsChart(controller: controller),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 3,
                        children: [
                          Text(
                            ar ? 'الأرباح والطلبات' : 'Earnings & orders',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '(${entries.length} ${ar ? 'طلبات' : 'orders'})',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          controller.selectPeriod(EarningsPeriod.all),
                      child: Text(
                        ar ? 'عرض الكل' : 'View all',
                        style: TextStyle(
                          fontFamily:
                              Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.fontFamily ??
                              'Roboto',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  _EmptyEarnings(vendorId: controller.vendorId)
                else
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _LedgerCard(entry: entry),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.controller});
  final EarningsController controller;
  @override
  Widget build(BuildContext context) {
    final l = EarningsLabels(context);
    final totals = controller.totals;
    final change = controller.weekChangePercent;
    return OrderPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l.net,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (change != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Text(
                    '${change >= 0 ? '↗ +' : '↘ '}${change.toStringAsFixed(0)}% ${l.ar ? 'عن الأسبوع السابق' : 'vs last week'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${l.ar ? 'أرباحك' : 'You earned'} ${orderMoney(context, totals.net)}',
            key: const Key('earnings-net-total'),
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${l.commission}: ${orderMoney(context, totals.commission)}',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            '${l.gross}: ${orderMoney(context, totals.gross)}',
            style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                  size: 23,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.ar
                            ? 'أرباح مسجّلة بعد التسليم'
                            : 'Revenue recorded after delivery',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l.ar
                            ? 'لم يتم تحويل هذه المبالغ إلى حسابك.'
                            : 'These amounts have not been paid out.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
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

class _EarningsChart extends StatefulWidget {
  const _EarningsChart({required this.controller});
  final EarningsController controller;
  @override
  State<_EarningsChart> createState() => _EarningsChartState();
}

class _EarningsChartState extends State<_EarningsChart> {
  int? selected;
  @override
  Widget build(BuildContext context) {
    final l = EarningsLabels(context);
    final c = widget.controller;
    final buckets = c.chartBuckets;
    final maximum = buckets.fold<double>(
      0,
      (value, bucket) => math.max(value, bucket.net),
    );
    final peak = buckets.indexWhere((b) => b.net == maximum);
    final highlight = selected != null && selected! < buckets.length
        ? selected!
        : peak;
    final locale = Localizations.localeOf(context).languageCode;
    final title = c.period == EarningsPeriod.all
        ? (l.ar ? 'تفصيل شهري' : 'Monthly breakdown')
        : (l.ar ? 'تفصيل يومي' : 'Daily breakdown');
    return OrderPanel(
      key: const Key('earnings-chart'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                c.period == EarningsPeriod.all
                    ? (l.ar ? 'آخر ١٢ شهرًا' : 'Last 12 months')
                    : '${buckets.length} ${l.ar ? 'أيام' : 'days'}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 178,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var index = 0; index < buckets.length; index++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: buckets.length > 12 ? 1 : 4,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (index == highlight &&
                              maximum > 0 &&
                              buckets.length <= 12)
                            FittedBox(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  orderMoney(context, buckets[index].net),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 5),
                          Tooltip(
                            message:
                                '${DateFormat.yMMMd(locale).format(buckets[index].date)}: ${orderMoney(context, buckets[index].net)}',
                            child: GestureDetector(
                              onTap: () => setState(() => selected = index),
                              child: Container(
                                key: ValueKey('earnings-bar-$index'),
                                width: double.infinity,
                                height: maximum == 0
                                    ? 2
                                    : math.max(
                                        2,
                                        buckets[index].net / maximum * 104,
                                      ),
                                decoration: BoxDecoration(
                                  color: maximum > 0 && index == highlight
                                      ? AppColors.primary
                                      : const Color(0xFFE3F1E8),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 24,
                            child: index % (buckets.length > 12 ? 5 : 1) == 0
                                ? Text(
                                    (c.period == EarningsPeriod.week
                                            ? DateFormat.E(locale)
                                            : c.period == EarningsPeriod.month
                                            ? DateFormat.d(locale)
                                            : DateFormat.MMM(locale))
                                        .format(buckets[index].date),
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: index == highlight
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  )
                                : null,
                          ),
                        ],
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

class _LedgerCard extends StatelessWidget {
  const _LedgerCard({required this.entry});
  final LedgerEntry entry;
  @override
  Widget build(BuildContext context) {
    final l = EarningsLabels(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l.order(orderReference(entry.orderId)),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Text(
                l.ar ? 'مسجّل' : 'Recorded',
                style: TextStyle(fontSize: 10, color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          orderDate(context, entry.createdAt),
          style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              '${l.ar ? 'الإجمالي' : 'Gross'}: ${orderMoney(context, entry.gross)}',
              style: const TextStyle(fontSize: 11),
            ),
            Text(
              '•  ${l.ar ? 'الرسوم' : 'Fee'}: −${orderMoney(context, entry.commission)}',
              style: TextStyle(fontSize: 11, color: AppColors.error),
            ),
          ],
        ),
      ],
    );
    final amount = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '+${orderMoney(context, entry.net)}',
          style: TextStyle(
            fontSize: 16,
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          l.net,
          style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
        ),
      ],
    );
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey('ledger-order-${entry.orderId}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => GoRouter.maybeOf(context)?.pushNamed(
          AppRoutes.cookOrderDetails,
          pathParameters: {'orderId': entry.orderId},
        ),
        child: Container(
          key: ValueKey('ledger-entry-${entry.orderId}'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: AppColors.surface,
                child: Icon(
                  Icons.shopping_bag_outlined,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [details, const SizedBox(height: 12), amount],
                      )
                    : Row(
                        children: [
                          Expanded(child: details),
                          const SizedBox(width: 8),
                          amount,
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyEarnings extends StatelessWidget {
  const _EmptyEarnings({required this.vendorId});
  final String vendorId;
  @override
  Widget build(BuildContext context) {
    final l = EarningsLabels(context);
    return Container(
      key: const Key('earnings-empty'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 56,
            backgroundColor: AppColors.surface,
            child: Icon(
              Icons.savings_outlined,
              size: 54,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l.empty,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            l.emptyHint,
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.7),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.card,
              side: BorderSide.none,
            ),
            onPressed: () => GoRouter.maybeOf(context)?.pushNamed(
              AppRoutes.cookProfile,
              pathParameters: {'vendorId': vendorId},
            ),
            icon: const Icon(Icons.storefront_outlined),
            label: Text(l.ar ? 'عرض ملف المطبخ' : 'Open kitchen profile'),
          ),
        ],
      ),
    );
  }
}
