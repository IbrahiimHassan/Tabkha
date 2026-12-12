import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/insights/insight_repository.dart';
import '../../../core/models/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/subscriptions/subscription_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../orders/widgets/cook_order_widgets.dart' show OrderFailureBanner;
import '../premium_controller.dart';
import '../premium_labels.dart';
import '../widgets/premium_widgets.dart';

class CookPlanScope extends StatelessWidget {
  const CookPlanScope({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthController>().session;
    if (session.user?.role != UserRole.cook ||
        session.vendor?.isVerified != true ||
        session.vendor?.verificationStatus != VerificationStatus.verified) {
      return Scaffold(
        appBar: PremiumHeader(title: title),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              PremiumLabels(context).unavailable,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return ChangeNotifierProvider(
      key: ValueKey('plan-${session.user!.uid}'),
      create: (context) => PremiumController(
        context.read<SubscriptionRepository>(),
        session.user!.uid,
      )..start(),
      child: child,
    );
  }
}

class PremiumPlanScreen extends StatelessWidget {
  const PremiumPlanScreen({super.key});
  @override
  Widget build(BuildContext context) => CookPlanScope(
    title: PremiumLabels(context).title,
    child: const _PlanView(),
  );
}

class _PlanView extends StatefulWidget {
  const _PlanView();
  @override
  State<_PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<_PlanView> {
  bool _preparing = false;
  bool _insightFailed = false;
  Future<void> _change(PremiumController plan, bool enabled) async {
    final insights = context.read<InsightRepository>();
    await plan.setPremium(enabled);
    if (!mounted || plan.saveFailed || !enabled) return;
    setState(() {
      _preparing = true;
      _insightFailed = false;
    });
    try {
      await insights.requestLatest(plan.vendorId);
    } catch (_) {
      if (mounted) setState(() => _insightFailed = true);
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    final plan = context.watch<PremiumController>();
    return Scaffold(
      appBar: PremiumHeader(title: l.title),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            key: const Key('premium-plan-list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              if (plan.loading)
                const Center(child: CircularProgressIndicator())
              else if (plan.loadFailed)
                OrderFailureBanner(message: l.loadError, onRetry: plan.start)
              else ...[
                const _Hero(),
                const SizedBox(height: 24),
                PremiumPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            l.text('Included Privileges', 'المزايا المتاحة'),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l.text('4 Exclusive Perks', '٤ مزايا حصرية'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _Benefit(
                        icon: Icons.recommend_outlined,
                        title: l.text(
                          'Top Neighborhood Spotlight',
                          'ظهور مميز في منطقتك',
                        ),
                        detail: l.text(
                          'Featured placement preview for your home kitchen.',
                          'معاينة الظهور المميز لمطبخك المنزلي.',
                        ),
                      ),
                      _Benefit(
                        icon: Icons.query_stats,
                        title: l.text(
                          'Revenue Optimization Suite',
                          'متابعة أداء الإيرادات',
                        ),
                        detail: l.text(
                          'See your sales, commission and net earnings in one place.',
                          'راجع مبيعاتك وعمولاتك وصافي أرباحك في مكان واحد.',
                        ),
                      ),
                      _Benefit(
                        icon: Icons.psychology_alt_outlined,
                        title: l.text(
                          'Weekly AI Kitchen Insight',
                          'ملخص أسبوعي ذكي لمطبخك',
                        ),
                        detail: l.text(
                          'Your first insight right away, followed by a fresh weekly recap.',
                          'ملخصك الأول فورًا، ثم تقرير متجدد كل أسبوع.',
                        ),
                      ),
                      _Benefit(
                        icon: Icons.support_agent,
                        title: l.text(
                          'Dedicated Concierge Support',
                          'دعم مخصص للطهاة',
                        ),
                        detail: l.text(
                          'A preview of dedicated support in a future paid plan.',
                          'معاينة الدعم المخصص ضمن خطة مدفوعة مستقبلًا.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (plan.premium || plan.expired)
                  _active(plan, l)
                else
                  _pricing(plan, l),
                if (plan.saveFailed) ...[
                  const SizedBox(height: 12),
                  OrderFailureBanner(message: l.saveError),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _pricing(PremiumController plan, PremiumLabels l) => PremiumPanel(
    padding: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: l.text('199 EGP', '١٩٩ جنيه'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 27,
                    ),
                  ),
                  TextSpan(
                    text: l.text(' / month', ' / شهر'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            PremiumPill(l.text('Simulation', 'محاكاة')),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l.text(
            'Illustrative plan price. No payment is collected.',
            'سعر توضيحي للخطة. لن يتم تحصيل أي مبلغ.',
          ),
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 18),
        PremiumPanel(
          color: const Color(0xFFFFDDB5),
          child: Row(
            children: [
              const Icon(Icons.redeem, color: Color(0xFF835400)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l.text(
                    'Try Premium completely free in this simulation',
                    'جرّب بريميوم مجانًا بالكامل في هذه المحاكاة',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('premium-toggle'),
          onPressed: plan.canChange ? () => _change(plan, true) : null,
          child: plan.saving
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      l.text('Subscribe to Premium', 'اشترك في بريميوم'),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    PremiumPill(
                      l.text('SIMULATION', 'محاكاة'),
                      color: AppColors.herb,
                      foreground: AppColors.mint,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        Text(
          l.simulation,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 8),
        Text(
          l.free,
          key: const Key('premium-status'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget _active(PremiumController plan, PremiumLabels l) => PremiumPanel(
    padding: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PremiumPill(
                  plan.expired ? l.expired : l.enabled,
                  icon: Icons.check_circle_outline,
                ),
              ),
            ),
            const CircleAvatar(
              radius: 21,
              backgroundColor: AppColors.surface,
              child: Icon(Icons.verified_outlined, color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l.text('Hearth Pro Tier', 'باقة هيرث برو'),
          key: const Key('premium-status'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 18),
        PremiumPanel(
          color: AppColors.surfaceLow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.event_repeat_outlined, size: 21),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.text('Your Premium membership', 'عضويتك في بريميوم'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                plan.managed ? l.managed : l.simulation,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_preparing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            l.text('Preparing your first insight…', 'جارٍ إعداد ملخصك الأول…'),
          ),
          const SizedBox(height: 12),
        ],
        if (_insightFailed) ...[
          Text(
            l.text(
              'Premium is active. Open insights to retry preparing your report.',
              'بريميوم مفعّل. افتح الملخصات لإعادة محاولة إعداد تقريرك.',
            ),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          key: const Key('premium-view-insights'),
          onPressed: () =>
              GoRouter.maybeOf(context)?.pushNamed(AppRoutes.weeklyInsight),
          icon: const Icon(Icons.auto_awesome_outlined),
          label: Text(
            l.viewInsights,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () =>
              GoRouter.maybeOf(context)?.pushNamed(AppRoutes.earnings),
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: Text(
            l.viewEarnings,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (!plan.managed) ...[
          const SizedBox(height: 10),
          TextButton.icon(
            key: const Key('premium-toggle'),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.surfaceLow,
              foregroundColor: AppColors.error,
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: plan.canChange ? () => _change(plan, false) : null,
            icon: const Icon(Icons.cancel_outlined, size: 19),
            label: Text(
              l.text('Cancel Subscription', 'إلغاء الاشتراك'),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    final l = PremiumLabels(context);
    return PremiumPanel(
      color: AppColors.primary,
      padding: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.star_outline,
                color: AppColors.saffron,
                size: 17,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  l.text('Cook Tier · Hearth Pro', 'باقة الطهاة · هيرث برو'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.workspace_premium_outlined,
                color: AppColors.saffron,
                size: 26,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            l.text(
              'Grow your home kitchen with Tabkha Premium',
              'طوّر مطبخك المنزلي مع طبخة بريميوم',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w700,
              height: 1.28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.text(
              'Reach more hungry neighbors in your district and elevate your culinary craft with automated kitchen intelligence and spotlight positioning.',
              'تواصل مع جيران أكثر في منطقتك وطوّر إبداعاتك في الطهي مع تحليلات ذكية لمطبخك ومعاينة الظهور المميز.',
            ),
            style: const TextStyle(
              color: Color(0xFFB8E6CA),
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 21,
          backgroundColor: AppColors.surfaceLow,
          child: Icon(icon, color: AppColors.primary, size: 21),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
          ),
        ),
      ],
    ),
  );
}
