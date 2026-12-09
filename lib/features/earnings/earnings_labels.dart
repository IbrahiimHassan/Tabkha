import 'package:flutter/widgets.dart';

import 'earnings_controller.dart';

class EarningsLabels {
  EarningsLabels(BuildContext context)
    : ar = Localizations.localeOf(context).languageCode == 'ar';

  final bool ar;
  String get title => ar ? 'الأرباح' : 'Earnings';
  String get net => ar ? 'صافي الأرباح' : 'Net earnings';
  String get gross => ar ? 'إجمالي المبيعات' : 'Gross sales';
  String get commission => ar ? 'عمولة المنصة' : 'Platform commission';
  String get entries => ar ? 'سجل الأرباح' : 'Earnings ledger';
  String get hint => ar
      ? 'تُسجّل أرباح الطلبات عند اكتمال تسليمها. هذه المبالغ لا تعني تحويل دفعة إلى حسابك.'
      : 'Order earnings are recorded after delivery. These amounts do not indicate a payout to your account.';
  String get empty =>
      ar ? 'لا توجد أرباح لهذه الفترة' : 'No earnings for this period';
  String get emptyHint => ar
      ? 'ستظهر الطلبات المكتملة هنا عند تسجيل أرباحها.'
      : 'Completed orders appear here when their earnings are recorded.';
  String get error => ar
      ? 'تعذّر تحميل الأرباح. تحقق من الاتصال وحاول مرة أخرى.'
      : 'Could not load earnings. Check your connection and try again.';
  String get unavailable => ar
      ? 'يتطلب عرض الأرباح حساب مطبخ موثّق.'
      : 'A verified kitchen account is required to view earnings.';
  String get premium => ar ? 'خطة بريميوم' : 'Premium plan';
  String get insight => ar ? 'رؤى الأسبوع' : 'Weekly insights';
  String get details => ar ? 'عرض الطلب' : 'View order';
  String count(int value) =>
      ar ? '$value طلبات مكتملة' : '$value completed orders';
  String order(String id) => ar ? 'طلب #$id' : 'Order #$id';
  String period(EarningsPeriod period) => switch (period) {
    EarningsPeriod.week => ar ? 'هذا الأسبوع' : 'This week',
    EarningsPeriod.month => ar ? 'هذا الشهر' : 'This month',
    EarningsPeriod.all => ar ? 'كل الفترات' : 'All time',
  };
}
