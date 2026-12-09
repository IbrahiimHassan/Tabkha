import 'package:flutter/widgets.dart';
import 'package:cloud_functions/cloud_functions.dart';

class PremiumLabels {
  PremiumLabels(BuildContext context)
    : ar = Localizations.localeOf(context).languageCode == 'ar';
  final bool ar;
  String text(String english, String arabic) => ar ? arabic : english;
  String get title => ar ? 'خطة بريميوم للطهاة' : 'Cook Premium Plan';
  String get insightTitle => ar ? 'ملخص الأسبوع' : 'Weekly Insight';
  String get simulation => ar
      ? 'تجربة مجانية بدون دفع أو تجديد تلقائي.'
      : 'Free simulation. No payment or automatic renewal.';
  String get free => ar ? 'الخطة المجانية' : 'Free plan';
  String get enabled => ar ? 'بريميوم مفعّل' : 'Premium is enabled';
  String get expired => ar ? 'انتهت صلاحية بريميوم' : 'Premium has expired';
  String get activate =>
      ar ? 'تفعيل بريميوم التجريبي' : 'Enable simulated Premium';
  String get deactivate => ar ? 'العودة للخطة المجانية' : 'Return to Free';
  String get managed => ar
      ? 'تتم إدارة هذه الخطة بواسطة المسؤول.'
      : 'This plan is managed by an administrator.';
  String get benefits => ar ? 'مزايا بريميوم' : 'Premium benefits';
  String get featured =>
      ar ? 'معاينة الظهور المميز' : 'Featured placement preview';
  String get featuredDetail => ar
      ? 'جرّب ترقية مطبخك إلى بريميوم.'
      : 'Preview a Premium upgrade for your kitchen.';
  String get analytics => ar ? 'متابعة أداء المطبخ' : 'Kitchen performance';
  String get analyticsDetail => ar
      ? 'راجع مبيعاتك وعمولاتك وصافي أرباحك.'
      : 'Review sales, commission and net earnings.';
  String get weeklyDetail => ar
      ? 'ملخص أسبوعي من طلبات مطبخك.'
      : 'A weekly summary based on your own orders.';
  String get viewEarnings => ar ? 'عرض الأرباح' : 'View earnings';
  String get viewInsights => ar ? 'عرض ملخص الأسبوع' : 'View weekly insights';
  String get retry => ar ? 'إعادة المحاولة' : 'Retry';
  String get loadError => ar
      ? 'تعذّر تحميل الخطة. حاول مرة أخرى.'
      : 'Could not load your plan. Please retry.';
  String get saveError => ar
      ? 'تعذّر تغيير الخطة. حاول مرة أخرى.'
      : 'Could not change your plan. Please retry.';
  String get unavailable => ar
      ? 'هذه الصفحة متاحة للطهاة المعتمدين فقط.'
      : 'This page is available to verified cooks.';
  String get locked => ar
      ? 'فعّل بريميوم لعرض ملخصات مطبخك الأسبوعية.'
      : 'Enable Premium to view your kitchen’s weekly insights.';
  String get schedule => ar
      ? 'يُعدّ الملخص كل اثنين الساعة ٩ صباحًا بتوقيت القاهرة عن الأسبوع السابق.'
      : 'Summaries arrive Mondays at 09:00 Cairo time for the previous week.';
  String get empty => ar
      ? 'لم يصل ملخصك الأول بعد.'
      : 'Your first weekly insight has not arrived yet.';
  String get insightError => ar
      ? 'تعذّر تحميل الملخصات. حاول مرة أخرى.'
      : 'Could not load weekly insights. Please retry.';
  String get weekOf => ar ? 'الأسبوع الذي يبدأ في' : 'Week of';
  String get orders => ar ? 'الطلبات المكتملة' : 'Completed orders';
  String get sales => ar ? 'إجمالي المبيعات' : 'Gross sales';
  String get topDish => ar ? 'الطبق الأكثر مبيعًا' : 'Best-selling dish';
  String get busiestDay => ar ? 'اليوم الأكثر نشاطًا' : 'Busiest day';

  String generationFailure(Object error) {
    final code = error is FirebaseFunctionsException ? error.code : null;
    return switch (code) {
      'failed-precondition' => text(
        'AI insights need an administrator to finish setup.',
        'تحتاج الملخصات الذكية إلى إكمال الإعداد بواسطة المسؤول.',
      ),
      'not-found' || 'unimplemented' => text(
        'The insights service is not available yet. Please try again later.',
        'خدمة الملخصات غير متاحة بعد. حاول لاحقًا.',
      ),
      'resource-exhausted' => text(
        'Insights are busy. Please try again in a few minutes.',
        'خدمة الملخصات مشغولة. حاول مرة أخرى بعد بضع دقائق.',
      ),
      'permission-denied' || 'unauthenticated' => text(
        'Your Premium access has changed. Reopen your plan to check your subscription.',
        'تغيّر وصولك إلى بريميوم. افتح خطتك للتحقق من اشتراكك.',
      ),
      'deadline-exceeded' => text(
        'Your report is taking longer than usual. Please retry shortly.',
        'يستغرق تقريرك وقتًا أطول من المعتاد. أعد المحاولة بعد قليل.',
      ),
      _ => text(
        'Could not prepare your latest report. Please try again.',
        'تعذّر إعداد أحدث تقرير لك. حاول مرة أخرى.',
      ),
    };
  }
}
