import 'package:flutter/widgets.dart';

String orderHistoryTitle(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar'
    ? 'سجل الطلبات'
    : 'Order history';
