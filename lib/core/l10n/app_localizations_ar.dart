// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'طبخة';

  @override
  String get appNameAr => 'Tabkha';

  @override
  String get tagline => 'اعرض طبقك في ٣٠ ثانية.\nكل كأنك في بيت حد.';

  @override
  String get largeText => 'نص كبير';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get or => 'أو';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginSubtitle => 'سجّل الدخول لتطلب أو لتدير مطبخك';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get emailHint => 'name@domain.com';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get forgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get loginButton => 'تسجيل الدخول';

  @override
  String get createNewAccount => 'إنشاء حساب جديد';

  @override
  String get trustBadge => 'سوق محلي مشفّر وموثّق';

  @override
  String get createAccountTitle => 'إنشاء حساب';

  @override
  String get createAccountSubtitle =>
      'انضم إلى مجتمع الطهاة المنزليين الموثّقين في مصر';

  @override
  String get iWantTo => 'أريد أن...';

  @override
  String get safeVerified => 'آمن وموثّق';

  @override
  String get roleCustomerTitle => 'أطلب الطعام';

  @override
  String get roleCustomerSub => 'اعثر على طهاة منزليين موثّقين بالقرب مني';

  @override
  String get roleCookTitle => 'أبيع طبخي';

  @override
  String get roleCookSub => 'افتح مطبخي المنزلي';

  @override
  String get roleCannotChange => 'لا يمكن تغيير هذا الاختيار لاحقًا.';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get homeCookingTitle => 'أكل بيت حقيقي';

  @override
  String get homeCookingSub => 'مطبوخ بحب في القاهرة والجيزة';

  @override
  String get agreeTerms => 'أوافق على شروط الخدمة وسياسة الخصوصية';

  @override
  String get createAccountButton => 'إنشاء الحساب';

  @override
  String get alreadyHaveAccount => 'لديك حساب بالفعل؟';

  @override
  String get logIn => 'تسجيل الدخول';

  @override
  String get forgotTitle => 'نسيت كلمة المرور';

  @override
  String get forgotSubtitle =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابطًا لإعادة التعيين.';

  @override
  String get sendResetLink => 'إرسال رابط إعادة التعيين';

  @override
  String get linkSentTitle => 'تم إرسال الرابط. تحقق من بريدك.';

  @override
  String linkSentBody(String email) {
    return 'أرسلنا رابط إعادة تعيين كلمة المرور إلى $email. تحقق من البريد المزعج إن لم تجده.';
  }

  @override
  String get needHelp =>
      'تحتاج مساعدة؟ تواصل مع دعم مضيفي مطابخ طبخة في أي وقت.';

  @override
  String get backToLogin => 'العودة لتسجيل الدخول';

  @override
  String get emailRequired => 'من فضلك أدخل بريدك الإلكتروني';

  @override
  String get emailInvalid => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get passwordRequired => 'من فضلك أدخل كلمة المرور';

  @override
  String get passwordTooShort => 'يجب ألا تقل كلمة المرور عن ٨ أحرف';

  @override
  String get nameRequired => 'من فضلك أدخل اسمك';

  @override
  String get phoneRequired => 'من فضلك أدخل رقم هاتفك';

  @override
  String get phoneInvalid => 'أدخل رقم هاتف صحيحًا';

  @override
  String get roleRequired => 'من فضلك اختر كيف ستستخدم طبخة';

  @override
  String get roleNotAllowed => 'لا يمكن اختيار هذا الدور';

  @override
  String get confirmMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get termsRequired => 'من فضلك وافق على الشروط للمتابعة';

  @override
  String get errEmailInUse => 'يوجد حساب بهذا البريد بالفعل';

  @override
  String get errInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get errTooManyRequests => 'محاولات كثيرة. حاول لاحقًا';

  @override
  String get errNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى';

  @override
  String get errGeneric => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get customerHomeTitle => 'الرئيسية';

  @override
  String get cookDashboardTitle => 'لوحة الطاهي';

  @override
  String get underReviewTitle => 'طلبك قيد المراجعة';

  @override
  String get rejectedTitle => 'تم رفض طلبك';

  @override
  String get suspendedTitle => 'تم تعليق مطبخك';

  @override
  String get onboardingTitle => 'جهّز مطبخك';

  @override
  String get adminQueueTitle => 'قائمة الطلبات';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSection => 'اللغة';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get appearanceSection => 'المظهر';

  @override
  String get largeTextMode => 'وضع النص الكبير';

  @override
  String get largeTextSub => 'يجعل النص أكبر وأسهل في القراءة';

  @override
  String get accountSection => 'الحساب';

  @override
  String get aboutSection => 'حول';

  @override
  String get termsPrivacy => 'الشروط وسياسة الخصوصية';

  @override
  String get aboutTabkha => 'عن طبخة';

  @override
  String get aboutBody =>
      'طبخة تربط الطهاة المنزليين الموثّقين بمن يريدون أكل بيت.';

  @override
  String get versionLabel => 'الإصدار';

  @override
  String get termsComingSoon => 'سيتم نشر الشروط وسياسة الخصوصية قبل الإطلاق.';

  @override
  String get close => 'إغلاق';

  @override
  String get logoutTitle => 'تسجيل الخروج؟';

  @override
  String get logoutBody => 'ستحتاج إلى تسجيل الدخول مرة أخرى لاستخدام طبخة.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get statusSubmitted => 'تم الإرسال';

  @override
  String get statusInReview => 'قيد المراجعة';

  @override
  String get statusApproved => 'تمت الموافقة';

  @override
  String get underReviewBody =>
      'نراجع بياناتك الآن. يستغرق ذلك عادةً من يوم إلى يومين.';

  @override
  String get underReviewNote => 'سنخطرك فور انتهاء المراجعة.';

  @override
  String get rejectedBody =>
      'يحتاج طلبك إلى تعديلات قبل أن نتمكن من الموافقة عليه.';

  @override
  String get rejectionReasonLabel => 'سبب الرفض من المشرف';

  @override
  String get noReasonGiven => 'لم يتم ذكر سبب.';

  @override
  String get editResubmit => 'تعديل وإعادة الإرسال';

  @override
  String get suspendedBody =>
      'تم تعليق مطبخك ولا يمكنه استقبال الطلبات. بياناتك للعرض فقط.';

  @override
  String get suspendedHelp => 'تعتقد أن هذا خطأ؟ تواصل مع دعم طبخة.';

  @override
  String get readOnlyBadge => 'للعرض فقط';

  @override
  String get settingsTooltip => 'الإعدادات';

  @override
  String get cartTitle => 'سلة مشترياتك';

  @override
  String get cartCurrency => 'ج.م';

  @override
  String get cartVerified => 'موثّق';

  @override
  String get cartOneCook => 'يمكن أن تحتوي السلة على أطباق من مطبخ واحد فقط';

  @override
  String get cartSwipeHint => 'اسحب لإزالة الطبق';

  @override
  String get cartPromoTitle => 'كود الخصم';

  @override
  String get cartPromoHint => 'أدخل كود الخصم';

  @override
  String get cartApply => 'تطبيق';

  @override
  String get cartChange => 'تغيير';

  @override
  String get cartRemovePromo => 'إزالة كود الخصم';

  @override
  String get cartPromoInvalid => 'هذا الكود غير صالح أو لم يعد متاحًا.';

  @override
  String get cartPromoUnavailable =>
      'أكواد الخصم غير متاحة حاليًا. حاول مرة أخرى عند إتمام الطلب.';

  @override
  String get cartSummary => 'ملخص الطلب';

  @override
  String get cartSubtotal => 'المجموع الفرعي';

  @override
  String get cartDelivery => 'رسوم التوصيل';

  @override
  String get cartFree => 'مجانًا';

  @override
  String get cartTotal => 'الإجمالي';

  @override
  String get cartContinue => 'المتابعة لإتمام الطلب';

  @override
  String get cartEmptyTitle => 'سلة مشترياتك فارغة';

  @override
  String get cartEmptyBody =>
      'أضف وجبات بيتية لذيذة من مطابخ موثّقة بالقرب منك.';

  @override
  String get cartBrowseCooks => 'تصفّح المطابخ';

  @override
  String get cartStorageError =>
      'تعذّر تحميل السلة أو حفظها على هذا الجهاز. حاول مرة أخرى.';

  @override
  String get cartRetry => 'حاول مرة أخرى';

  @override
  String get cartStartNewTitle => 'هل تريد بدء سلة جديدة؟';

  @override
  String get cartStartNew => 'بدء سلة جديدة';

  @override
  String get cartKeepCurrent => 'الاحتفاظ بالسلة الحالية';

  @override
  String get checkoutTitle => 'إتمام الطلب';

  @override
  String cartPromoApplied(String code, int percent) {
    return 'تم تطبيق $code، خصم $percent٪';
  }

  @override
  String cartDiscount(String code) {
    return 'الخصم ($code)';
  }

  @override
  String cartRemoveItem(String name) {
    return 'إزالة $name';
  }

  @override
  String cartIncrease(String name) {
    return 'زيادة كمية $name';
  }

  @override
  String cartDecrease(String name) {
    return 'تقليل كمية $name';
  }

  @override
  String cartQuantity(int quantity) {
    return 'الكمية: $quantity';
  }

  @override
  String cartStartNewBody(String kitchen) {
    return 'تحتوي السلة على أطباق من $kitchen. بدء سلة جديدة سيستبدلها بأطباق من المطبخ الجديد.';
  }

  @override
  String get checkoutDeliveryMethod => 'طريقة الاستلام';

  @override
  String get checkoutFreshKitchen => 'طازج من المطبخ';

  @override
  String get checkoutPickup => 'استلام من المطبخ';

  @override
  String get checkoutCookDelivers => 'توصيل من المطبخ';

  @override
  String get checkoutDeliveryAddress => 'عنوان التوصيل';

  @override
  String get checkoutAddAddress => 'إضافة عنوان التوصيل';

  @override
  String get checkoutAddressHint => 'الشارع والمبنى والمنطقة';

  @override
  String get checkoutAddressDetails => 'الدور والشقة وتعليمات التوصيل';

  @override
  String get checkoutAddressRequired => 'أضف عنوان التوصيل أولاً.';

  @override
  String get checkoutAddressInvalid => 'أدخل عنوان الشارع والمبنى بالكامل.';

  @override
  String get checkoutSaveAddress => 'حفظ العنوان';

  @override
  String get checkoutKitchenAddress => 'عنوان المطبخ';

  @override
  String get checkoutPickupNote => 'استلم طلبك مباشرةً من المطبخ.';

  @override
  String get checkoutPreparation => 'التحضير والوقت';

  @override
  String get checkoutAsap => 'في أقرب وقت';

  @override
  String checkoutCutoff(String time) {
    return 'يغلق استقبال الطلبات الساعة $time';
  }

  @override
  String get checkoutPaymentMethod => 'طريقة الدفع';

  @override
  String get checkoutCash => 'الدفع نقداً عند التوصيل';

  @override
  String get checkoutCashPickup => 'الدفع نقداً عند الاستلام';

  @override
  String get checkoutCashDescription => 'ادفع عند استلام طلبك';

  @override
  String get checkoutCard => 'بطاقة';

  @override
  String get checkoutCardDescription => 'بطاقة خصم أو ائتمان';

  @override
  String get checkoutTestBadge => 'تجريبي';

  @override
  String get checkoutPreviewTitle => 'معاينة إتمام الطلب';

  @override
  String get checkoutPreviewBody => 'تُحفظ الطلبات التجريبية على هذا الجهاز.';

  @override
  String get checkoutUnavailable =>
      'لم يتم ربط إتمام الطلب بعد. يمكنك مراجعة الطلب والعودة إلى السلة.';

  @override
  String get checkoutTotal => 'المبلغ الإجمالي';

  @override
  String get checkoutFeesNote => 'شامل رسوم المطبخ';

  @override
  String get checkoutCookConfirms => 'يؤكد المطبخ طلبك بعد إرساله.';

  @override
  String get checkoutPlaceOrder => 'إرسال الطلب';

  @override
  String get checkoutContinueCard => 'المتابعة للدفع بالبطاقة';

  @override
  String get checkoutProcessing => 'جارٍ إرسال الطلب…';

  @override
  String get checkoutSaveFailed =>
      'تعذّر حفظ الطلب. سلتك ما زالت موجودة، حاول مرة أخرى.';

  @override
  String get checkoutViewCart => 'العودة إلى السلة';

  @override
  String get checkoutCancel => 'إلغاء';

  @override
  String get checkoutPromo => 'إضافة كود خصم';

  @override
  String get checkoutPaymentTitle => 'الدفع بالبطاقة';

  @override
  String get checkoutPaymentPreview => 'معاينة الدفع';

  @override
  String get checkoutPaymentPreviewBody =>
      'لن يتم خصم أي مبلغ. سيتم ربط الدفع عبر باي موب في الخطوة التالية.';

  @override
  String get checkoutTestCard => 'بطاقة تجريبية';

  @override
  String get checkoutCardHolder => 'حامل البطاقة';

  @override
  String get checkoutCardHolderValue => 'عميل طبخة';

  @override
  String get checkoutSecureTitle => 'الدفع الآمن بالبطاقة';

  @override
  String get checkoutSecureBody =>
      'ستُدخل بيانات بطاقتك في صفحة الدفع الآمنة لباي موب.';

  @override
  String get checkoutPreviewPay => 'معاينة الدفع';

  @override
  String get checkoutPreviewDecline => 'معاينة رفض الدفع';

  @override
  String get checkoutPaymentProcessing => 'جارٍ معالجة الدفع…';

  @override
  String get checkoutPaymentProcessingBody => 'يرجى إبقاء هذه الشاشة مفتوحة.';

  @override
  String get checkoutPaymentFailed => 'تم رفض الدفع';

  @override
  String get checkoutPaymentFailedBody =>
      'لم يُخصم أي مبلغ. سلتك وبيانات الطلب محفوظة. حاول مجدداً أو اختر الدفع نقداً.';

  @override
  String get checkoutReturn => 'العودة لإتمام الطلب';

  @override
  String get checkoutPaymobPending => 'لم يتم ربط بيئة باي موب التجريبية بعد.';

  @override
  String get checkoutOrderPlaced => 'تم إرسال الطلب!';

  @override
  String get checkoutBrand => 'أكل بيتي طازج';

  @override
  String checkoutOrderPending(String kitchen) {
    return 'سيؤكد $kitchen طلبك قريباً';
  }

  @override
  String checkoutOrderLabel(String reference) {
    return 'طلب #$reference';
  }

  @override
  String get checkoutAwaitingCook => 'في انتظار تأكيد المطبخ';

  @override
  String get checkoutLocalOrder => 'هذا طلب تجريبي محفوظ على جهازك.';

  @override
  String get checkoutViewDetails => 'عرض تفاصيل الطلب';

  @override
  String get checkoutBackHome => 'العودة للرئيسية';

  @override
  String get checkoutMissingOrder => 'لم نتمكن من العثور على هذا الطلب.';

  @override
  String get checkoutScheduledFor => 'الوقت المطلوب';

  @override
  String get checkoutDeliveryFeeNote =>
      'الاستلام من المطبخ مجاني. رسوم التوصيل التجريبية ١٥ جنيهاً.';

  @override
  String get checkoutReceiptTitle => 'تفاصيل الطلب';

  @override
  String get checkoutEmptyBody => 'أضف طبقاً إلى السلة قبل إتمام الطلب.';

  @override
  String get checkoutPaidPreview => 'بطاقة · تمت الموافقة التجريبية';
}
