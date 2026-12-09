import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/insights/insight_repository.dart';
import '../../../core/models/insight.dart';
import '../../../core/models/vendor_stats.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vendor_stats/vendor_stats_repository.dart';
import '../../orders/widgets/cook_order_widgets.dart' show OrderFailureBanner;
import '../insight_feed_controller.dart';
import '../premium_controller.dart';
import '../premium_labels.dart';
import '../widgets/premium_widgets.dart';
import 'premium_plan_screen.dart';

class WeeklyInsightScreen extends StatelessWidget {
  const WeeklyInsightScreen({super.key});
  @override
  Widget build(BuildContext context) => CookPlanScope(
    title: PremiumLabels(context).insightTitle,
    child: const _InsightView(),
  );
}

class _InsightView extends StatelessWidget {
  const _InsightView();
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    final plan = context.watch<PremiumController>();
    return Scaffold(
      appBar: PremiumHeader(title: l.insightTitle),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: plan.loading
              ? const Center(child: CircularProgressIndicator())
              : plan.loadFailed
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: OrderFailureBanner(
                    message: l.loadError,
                    onRetry: plan.start,
                  ),
                )
              : !plan.premium
              ? const _LockedInsight()
              : ChangeNotifierProvider(
                  key: ValueKey('insights-${plan.vendorId}'),
                  create: (context) => InsightFeedController(
                    context.read<InsightRepository>(),
                    plan.vendorId,
                  )..start(),
                  child: const _InsightFeed(),
                ),
        ),
      ),
    );
  }
}

class _LockedInsight extends StatelessWidget {
  const _LockedInsight();
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 24),
        PremiumPanel(
          padding: 24,
          child: Column(
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.surfaceLow,
                child: Icon(Icons.lock_outline, color: AppColors.primary),
              ),
              const SizedBox(height: 18),
              Text(
                l.text(
                  'Unlock Weekly AI Insights',
                  'اكتشف ملخصاتك الأسبوعية الذكية',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l.locked,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.6),
              ),
              const SizedBox(height: 8),
              Text(
                l.text(
                  'Get your first report as soon as you subscribe.',
                  'احصل على تقريرك الأول بمجرد الاشتراك.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.6),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('unlock-premium'),
                onPressed: () =>
                    GoRouter.maybeOf(context)?.pushNamed(AppRoutes.premiumPlan),
                icon: const Icon(Icons.star_outline),
                label: Text(l.text('Unlock with Premium', 'فعّل مع بريميوم')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightFeed extends StatelessWidget {
  const _InsightFeed();
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    final feed = context.watch<InsightFeedController>();
    final report = feed.insights.firstOrNull;
    if (report == null && (feed.loading || feed.generating)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                l.text(
                  'Preparing your kitchen insight…',
                  'جارٍ إعداد ملخص مطبخك…',
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: feed.refresh,
      child: ListView(
        key: const Key('weekly-insight-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(Icons.schedule, size: 15, color: AppColors.primary),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.text(
                    'Updated every Monday at 09:00 · Cairo',
                    'يتجدد كل اثنين ٩ صباحًا · القاهرة',
                  ),
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
              const SizedBox(width: 8),
              PremiumPill(
                l.text('Premium', 'بريميوم'),
                color: const Color(0xFFFFDDB5),
                foreground: AppColors.onSurface,
                icon: Icons.star_outline,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (feed.generating) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 6),
            Text(
              l.text(
                'Refreshing your latest seven days…',
                'جارٍ تحديث آخر سبعة أيام…',
              ),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],
          if (feed.loadError != null) ...[
            OrderFailureBanner(message: l.insightError, onRetry: feed.start),
            const SizedBox(height: 12),
          ],
          if (feed.generationError != null) ...[
            OrderFailureBanner(
              message: l.generationFailure(feed.generationError!),
              onRetry: feed.refresh,
            ),
            const SizedBox(height: 12),
          ],
          if (report == null) ...[
            PremiumPanel(
              key: const Key('insights-empty'),
              padding: 24,
              child: Column(
                children: [
                  const Icon(
                    Icons.insights_outlined,
                    size: 40,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.text(
                      'Your kitchen insight is ready to begin',
                      'ابدأ ملخص مطبخك الآن',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.text(
                      'Generate a report from your latest orders. You do not need to wait until Monday.',
                      'أنشئ تقريرًا من أحدث طلباتك دون انتظار يوم الاثنين.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(height: 1.6),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: feed.generating ? null : feed.refresh,
                    child: Text(l.text('Generate my insight', 'أنشئ ملخصي')),
                  ),
                ],
              ),
            ),
          ] else ...[
            _Spotlight(report),
            const SizedBox(height: 16),
            _DailyOrders(report.metrics),
            const SizedBox(height: 16),
            _TopDishes(report.metrics),
            const SizedBox(height: 16),
            _SentimentCard(vendorId: feed.vendorId),
            const SizedBox(height: 16),
            if (feed.insights.length > 1)
              PremiumPanel(
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    l.text('Previous recaps', 'التقارير السابقة'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  children: [
                    for (final previous in feed.insights.skip(1))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _period(
                                context,
                                previous.metrics,
                                previous.weekOf,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              previous.text,
                              style: const TextStyle(fontSize: 14, height: 1.6),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

String _period(
  BuildContext context,
  Map<String, dynamic> metrics,
  DateTime fallback,
) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final start = DateTime.tryParse(metrics['periodStart']?.toString() ?? '');
  final end = DateTime.tryParse(metrics['periodEnd']?.toString() ?? '');
  if (start == null || end == null) {
    return DateFormat.yMMMd(locale).format(fallback.toUtc());
  }
  // The source dates are Cairo dates, already present on the daily buckets.
  final days = metrics['dailyOrders'];
  final first = days is List && days.isNotEmpty && days.first is Map
      ? DateTime.tryParse('${days.first['date']}')
      : null;
  final last = days is List && days.isNotEmpty && days.last is Map
      ? DateTime.tryParse('${days.last['date']}')
      : null;
  return '${DateFormat.MMMd(locale).format(first ?? start.toLocal())} – ${DateFormat.yMMMd(locale).format(last ?? end.toLocal())}';
}

class _Spotlight extends StatelessWidget {
  const _Spotlight(this.report);
  final Insight report;
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    final m = report.metrics;
    final day = DateTime.tryParse(m['busiestDay']?.toString() ?? '');
    final name = m['bestSellingDish'] as String?;
    final dayName = day == null
        ? null
        : DateFormat.EEEE(Localizations.localeOf(context).toLanguageTag())
              .format(day);
    final title = dayName == null
        ? l.text('Your kitchen at a glance', 'نظرة سريعة على مطبخك')
        : l.text(
            '$dayName is your best day.',
            'يوم $dayName هو الأكثر نشاطًا.',
          );
    final instant = m['reportKind'] == 'instant';
    return PremiumPanel(
      key: const Key('insight-spotlight'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 21,
                backgroundColor: Color(0xFFFFF0D7),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  color: Color(0xFF835400),
                  size: 23,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PremiumPill(
                      l.text('Weekly Chef Spotlight', 'أبرز ما يميز مطبخك'),
                      color: AppColors.mint,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                    if (name != null)
                      Text(
                        l.text(
                          '$name is your best-selling dish.',
                          '$name هو طبقك الأكثر مبيعًا.',
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(report.text, style: const TextStyle(fontSize: 15, height: 1.65)),
          const SizedBox(height: 12),
          Text(
            '${instant ? l.text('Latest seven days', 'آخر سبعة أيام') : l.text('Weekly recap', 'ملخص الأسبوع')} · ${_period(context, m, report.weekOf)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          PremiumPanel(
            color: AppColors.surfaceLow,
            padding: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_outline,
                  color: Color(0xFF835400),
                  size: 21,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name == null
                        ? l.text(
                            'Complete orders to uncover your busiest days and most popular dishes.',
                            'أكمل الطلبات للتعرّف على أيام نشاطك وأطباقك الأكثر طلبًا.',
                          )
                        : l.text(
                            'Plan portions around your best-selling dish and busiest day, then review as new orders arrive.',
                            'خطط للكميات حسب طبقك الأكثر مبيعًا ويوم نشاطك، وراجعها مع وصول الطلبات الجديدة.',
                          ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.6,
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

class _DailyOrders extends StatelessWidget {
  const _DailyOrders(this.metrics);
  final Map<String, dynamic> metrics;
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    final days = (metrics['dailyOrders'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final peak = days.fold<num>(
      0,
      (best, day) =>
          math.max(best, day['orders'] is num ? day['orders'] as num : 0),
    );
    return PremiumPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                l.text('Orders by Day', 'الطلبات حسب اليوم'),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
              ),
              PremiumPill(
                l.text(
                  '${metrics['completedOrders'] ?? 0} completed',
                  '${metrics['completedOrders'] ?? 0} مكتمل',
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l.text(
              'Completed orders in this report',
              'الطلبات المكتملة خلال فترة التقرير',
            ),
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (days.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                l.text(
                  'Daily totals will appear in your next report.',
                  'ستظهر الأعداد اليومية في تقريرك القادم.',
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: math.max(constraints.maxWidth, 300),
                  height:
                      180 +
                      (MediaQuery.textScalerOf(context).scale(16) / 16 - 1) *
                          48,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final day in days)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  '${day['orders'] ?? 0}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: peak == 0
                                      ? 2
                                      : math.max(
                                          2,
                                          105 *
                                              (day['orders'] as num? ?? 0) /
                                              peak,
                                        ),
                                  decoration: BoxDecoration(
                                    color: peak > 0 && day['orders'] == peak
                                        ? AppColors.primary
                                        : const Color(0xFFD7E7DC),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(9),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _dayLabel(context, day['date']?.toString()),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _dayLabel(BuildContext context, String? value) {
    final date = DateTime.tryParse(value ?? '');
    return date == null
        ? ''
        : DateFormat.E(Localizations.localeOf(context).toLanguageTag())
              .format(date);
  }
}

class _TopDishes extends StatelessWidget {
  const _TopDishes(this.metrics);
  final Map<String, dynamic> metrics;
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    final dishes = (metrics['topDishes'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final units = metrics['unitsSold'] is num ? metrics['unitsSold'] as num : 0;
    return PremiumPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.text('Top Dishes', 'أكثر الأطباق مبيعًا'),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.restaurant, size: 20, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l.text(
              'Portion share across this report',
              'نسبة الحصص خلال فترة التقرير',
            ),
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 18),
          if (dishes.isEmpty)
            Text(
              l.text(
                'Your top dishes appear after completed orders.',
                'تظهر أطباقك الأكثر مبيعًا بعد إكمال الطلبات.',
              ),
              style: const TextStyle(fontSize: 14, height: 1.6),
            ),
          for (var index = 0; index < dishes.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${dishes[index]['name'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${dishes[index]['quantity']} · ${units > 0 ? ((dishes[index]['quantity'] as num) / units * 100).round() : 0}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      minHeight: 12,
                      value: units > 0
                          ? ((dishes[index]['quantity'] as num) / units)
                                .clamp(0, 1)
                                .toDouble()
                          : 0,
                      color: index == 0
                          ? AppColors.primary
                          : index == dishes.length - 1
                          ? const Color(0xFFFFDDB5)
                          : const Color(0xFFD0E2D7),
                      backgroundColor: const Color(0xFFDDECE2),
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

class _SentimentCard extends StatefulWidget {
  const _SentimentCard({required this.vendorId});
  final String vendorId;
  @override
  State<_SentimentCard> createState() => _SentimentCardState();
}

class _SentimentCardState extends State<_SentimentCard> {
  late final Future<VendorStats?> _stats =
      context.read<VendorStatsRepository?>()?.get(widget.vendorId) ??
      Future.value(null);
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    return PremiumPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.favorite_border,
                color: Color(0xFF835400),
                size: 20,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.text('Customer Sentiment Pulse', 'آراء العملاء'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<VendorStats?>(
            future: _stats,
            builder: (context, snapshot) => Text(
              snapshot.data?.reviewSummary ??
                  l.text(
                    'Customer feedback will appear after your kitchen receives reviews.',
                    'تظهر آراء العملاء بعد أن يحصل مطبخك على تقييمات.',
                  ),
              style: const TextStyle(fontSize: 15, height: 1.65),
            ),
          ),
        ],
      ),
    );
  }
}
