// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get notificationView => 'عرض';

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
  String get errNoAccountForEmail => 'لا يوجد حساب بهذا البريد الإلكتروني.';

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
  String get adminQueueTitle => 'الطلبات';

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
  String get profileTitle => 'الملف الشخصي';

  @override
  String get profileTooltip => 'الملف الشخصي';

  @override
  String get editProfileTitle => 'تعديل الملف الشخصي';

  @override
  String get profileRoleCustomer => 'عميل';

  @override
  String get profileRoleCook => 'طاهٍ منزلي';

  @override
  String get profileRoleAdmin => 'مسؤول';

  @override
  String get profileEmailProtected => 'محمي';

  @override
  String get profileEmailNote => 'لا يمكن تغيير البريد الإلكتروني من هنا';

  @override
  String get profileSave => 'حفظ التغييرات';

  @override
  String get profileSaved => 'تم تحديث الملف الشخصي';

  @override
  String get profileSaveError => 'تعذر حفظ التغييرات. حاول مرة أخرى.';

  @override
  String get mapTitle => 'الطهاة بالقرب منك';

  @override
  String get mapNoCooks => 'لا يوجد طهاة لعرضهم على الخريطة الآن.';

  @override
  String get mapViewKitchen => 'عرض المطبخ';

  @override
  String get mapYouAreHere => 'أنت هنا';

  @override
  String get mapDefaultLocation =>
      'نعرض المنطقة حول القاهرة. فعّل الموقع لرؤية الطهاة القريبين منك.';

  @override
  String get profilePhotoUploadError =>
      'تعذر رفع الصورة. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get profileMyDishes => 'أطباقي';

  @override
  String get myDishesTitle => 'أطباقي';

  @override
  String get myDishesTooltip => 'أطباقي';

  @override
  String get dishesEmptyTitle => 'لا توجد أطباق بعد';

  @override
  String get dishesEmptyBody =>
      'ستظهر هنا الأطباق التي تضيفها لتبقي قائمتك محدّثة.';

  @override
  String get dishesLoadError => 'تعذر تحميل أطباقك. حاول مرة أخرى.';

  @override
  String get dishAvailable => 'متاح';

  @override
  String get dishHidden => 'مخفي عن العملاء';

  @override
  String get dishToggleError => 'تعذر تحديث هذا الطبق. حاول مرة أخرى.';

  @override
  String get editDishTitle => 'تعديل الطبق';

  @override
  String get dishNotFound => 'تعذر العثور على هذا الطبق.';

  @override
  String get dishNameEn => 'اسم الطبق (بالإنجليزية)';

  @override
  String get dishNameAr => 'اسم الطبق (بالعربية)';

  @override
  String get dishDescEn => 'الوصف (بالإنجليزية)';

  @override
  String get dishDescAr => 'الوصف (بالعربية)';

  @override
  String get dishPrice => 'السعر (جنيه)';

  @override
  String get dishServings => 'عدد الحصص';

  @override
  String get dishAvailability => 'متاح للطلب';

  @override
  String get dishAvailabilitySub =>
      'يرى العملاء الأطباق المتاحة فقط ويمكنهم طلبها.';

  @override
  String get dishNameRequired => 'أدخل اسم الطبق بلغة واحدة على الأقل';

  @override
  String get dishPriceInvalid => 'أدخل سعرًا أكبر من 0';

  @override
  String get dishServingsInvalid => 'أدخل عددًا صحيحًا لا يقل عن 1';

  @override
  String get dishSave => 'حفظ الطبق';

  @override
  String get dishSaved => 'تم تحديث الطبق';

  @override
  String get dishSaveError => 'تعذر حفظ هذا الطبق. حاول مرة أخرى.';

  @override
  String onboardingStepOf(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get onboardingStep1Title => 'مطبخك';

  @override
  String get onboardingStep1Sub => 'عرّف العملاء بمطبخك المنزلي.';

  @override
  String get kitchenNameLabel => 'اسم المطبخ';

  @override
  String get kitchenNameHint => 'مثال: مطبخ أم كريم';

  @override
  String get kitchenBioLabel => 'نبذة عن مطبخك (اختياري)';

  @override
  String get kitchenBioHint => 'ماذا تحب أن تطبخ؟';

  @override
  String get kitchenAddressLabel => 'عنوان المطبخ';

  @override
  String get kitchenAddressHint => 'الشارع، المنطقة، المدينة';

  @override
  String get kitchenAddressNote =>
      'نستخدمه لإظهارك للعملاء القريبين. تُعرض المنطقة فقط وليس باب منزلك.';

  @override
  String get kitchenNameRequired => 'أدخل اسم مطبخك';

  @override
  String get addressRequired => 'أدخل عنوان مطبخك';

  @override
  String get addressNotFound =>
      'تعذر العثور على هذا العنوان. تحقق منه وحاول مرة أخرى.';

  @override
  String get addressLookupFailed =>
      'تعذر التحقق من العنوان. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingBack => 'رجوع';

  @override
  String get onboardingStep2Title => 'هويتك';

  @override
  String get onboardingStep2Sub =>
      'نراجع هويتك مرة واحدة للحفاظ على أمان المجتمع. أنت وفريق المراجعة فقط من يراها.';

  @override
  String get idPhotoRequired => 'أضف صورة واضحة لهويتك';

  @override
  String get idPhotoPrivate => 'خاصة: لا تُعرض للعملاء أبدًا';

  @override
  String get photoTake => 'التقاط صورة';

  @override
  String get photoChoose => 'اختيار من المعرض';

  @override
  String get photoRemove => 'حذف الصورة';

  @override
  String get photoReplace => 'استبدال الصورة';

  @override
  String get photoPickError => 'تعذر فتح الصورة. حاول مرة أخرى.';

  @override
  String get onboardingStep3Title => 'المطبخ والنظافة';

  @override
  String get onboardingStep3Sub => 'أرِ العملاء أين يُحضَّر طعامهم.';

  @override
  String get kitchenPhotosLabel => 'صور المطبخ (من 1 إلى 5)';

  @override
  String get kitchenPhotoAdd => 'إضافة صورة';

  @override
  String get kitchenPhotosRequired => 'أضف صورة واحدة على الأقل للمطبخ';

  @override
  String get kitchenPhotosMax => 'يمكنك إضافة حتى 5 صور.';

  @override
  String get hygienePledgeText =>
      'أتعهد بالطبخ في مطبخ نظيف واتباع قواعد سلامة الغذاء واستخدام مكونات طازجة.';

  @override
  String get hygienePledgeRequired => 'يرجى الموافقة على تعهد النظافة للمتابعة';

  @override
  String get submitApplication => 'إرسال للمراجعة';

  @override
  String get submitApplicationError =>
      'تعذر إرسال طلبك. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get onboardingAlreadySubmitted => 'لقد أرسلت طلبك بالفعل.';

  @override
  String get resubmitPhotosNote =>
      'يرجى إضافة صورة هويتك وصور مطبخك مرة أخرى قبل إعادة الإرسال.';

  @override
  String get snapSpeakTitle => 'صوّر وتكلّم';

  @override
  String get snapSpeakIntro =>
      'صوّر طبقك واحكِ لنا عنه. سنكتب لك الإعلان، وأنتِ تراجعينه قبل نشره.';

  @override
  String get snapPhotoLabel => 'صورة الطبق';

  @override
  String get snapPhotoAdd => 'أضيفي صورة';

  @override
  String get voiceLabel => 'رسالة صوتية';

  @override
  String get voiceRecord => 'سجّلي رسالة صوتية';

  @override
  String get voiceRerecord => 'سجّلي مرة أخرى';

  @override
  String get voiceStop => 'إيقاف التسجيل';

  @override
  String get voiceRecording => 'جارٍ التسجيل... احكي لنا عن طبقك.';

  @override
  String get voiceRecorded => 'الرسالة الصوتية جاهزة';

  @override
  String get voiceMicDenied =>
      'الوصول إلى الميكروفون متوقف. اكتبي بضع كلمات عن طبقك بدلًا من ذلك، أو اسمحي بالميكروفون من إعدادات الهاتف.';

  @override
  String get voiceOrType => 'أو صِفيه بالكلمات';

  @override
  String get voiceTypeHint => 'مثال: محشي ورق عنب بالأرز يكفي ٤ أشخاص';

  @override
  String get snapGenerate => 'اكتبي لي الإعلان';

  @override
  String get snapGenerating => 'جارٍ كتابة الإعلان...';

  @override
  String get snapNeedPhoto => 'أضيفي صورة لطبقك.';

  @override
  String get snapNeedVoiceOrText => 'سجّلي رسالة صوتية أو اكتبي بضع كلمات.';

  @override
  String get snapErrorGenerate =>
      'تعذّر إنشاء المسودة. تحققي من اتصالك وحاولي مرة أخرى.';

  @override
  String get snapErrorDaily =>
      'وصلتِ إلى الحد اليومي للإعلانات بالذكاء الاصطناعي. حاولي غدًا.';

  @override
  String get snapErrorNotVerified =>
      'يمكن للطباخات الموثّقات فقط إضافة الأطباق.';

  @override
  String get snapErrorPublish =>
      'تعذّر نشر طبقك. تحققي من اتصالك وحاولي مرة أخرى.';

  @override
  String get draftResumeTitle => 'لديكِ إعلان غير مكتمل';

  @override
  String get draftResume => 'متابعة';

  @override
  String get draftDiscard => 'حذف';

  @override
  String get reviewTitle => 'راجعي إعلانك';

  @override
  String get reviewAiNote =>
      'كُتبت المسودة بالذكاء الاصطناعي من صورتك وصوتك. راجعي كل شيء، خصوصًا السعر ومسببات الحساسية، قبل النشر.';

  @override
  String get reviewPublish => 'نشر الطبق';

  @override
  String get reviewPublished => 'تم نشر طبقك.';

  @override
  String get reviewNoDraft => 'لا توجد مسودة للمراجعة.';

  @override
  String get allergensLabel => 'مسببات الحساسية';

  @override
  String get allergenGluten => 'الغلوتين';

  @override
  String get allergenDairy => 'الألبان';

  @override
  String get allergenNuts => 'المكسرات';

  @override
  String get allergenPeanuts => 'الفول السوداني';

  @override
  String get allergenEggs => 'البيض';

  @override
  String get allergenFish => 'السمك';

  @override
  String get allergenShellfish => 'المأكولات البحرية';

  @override
  String get allergenSoy => 'الصويا';

  @override
  String get allergenSesame => 'السمسم';

  @override
  String get addDish => 'إضافة طبق';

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
  String get cookContactTitle => 'تواصل مع الطباخ';

  @override
  String get cookContactSub =>
      'عندك ملاحظة أو شيء تضيفه؟ تواصل مع الطباخ الآن بعد قبول طلبك.';

  @override
  String get cookContactCall => 'اتصال';

  @override
  String get cookContactWhatsapp => 'واتساب';

  @override
  String get cookContactNoPhone => 'لم يضف الطباخ رقم هاتف.';

  @override
  String get cookContactError =>
      'تعذر تحميل بيانات التواصل. اضغط للمحاولة مرة أخرى.';

  @override
  String get cookContactOpenFailed => 'تعذر فتح التطبيق.';

  @override
  String get checkoutAddShort => 'إضافة';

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
  String get checkoutSecureTitle => 'الدفع الآمن بالبطاقة';

  @override
  String get checkoutSecureBody =>
      'أدخل بيانات بطاقتك أدناه. تعالج باي موب عملية الدفع بأمان.';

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
  String get checkoutViewDetails => 'عرض تفاصيل الطلب';

  @override
  String get checkoutBackHome => 'العودة للرئيسية';

  @override
  String get checkoutMissingOrder => 'لم نتمكن من العثور على هذا الطلب.';

  @override
  String get checkoutScheduledFor => 'الوقت المطلوب';

  @override
  String get checkoutDeliveryFeeNote =>
      'الاستلام من المطبخ مجاني. التوصيل مقابل ١٥ جنيهاً.';

  @override
  String get checkoutReceiptTitle => 'تفاصيل الطلب';

  @override
  String get checkoutEmptyBody => 'أضف طبقاً إلى السلة قبل إتمام الطلب.';

  @override
  String get checkoutLoadTestCart => 'تحميل السلة التجريبية';

  @override
  String get checkoutSandboxMode => 'وضع باي موب التجريبي';

  @override
  String get checkoutSandboxBody =>
      'يستخدم هذا الدفع بوابة باي موب التجريبية، دون خصم أموال حقيقية.';

  @override
  String get checkoutTestCardLabel => 'بطاقة باي موب التجريبية';

  @override
  String get checkoutCopyCard => 'نسخ رقم البطاقة التجريبية';

  @override
  String get checkoutTestCardDetails =>
      'تاريخ الانتهاء: 12/30 · رمز الأمان: 123';

  @override
  String get cardNumber => 'رقم البطاقة';

  @override
  String get cardHolder => 'الاسم على البطاقة';

  @override
  String get cardHolderPlaceholder => 'اسمك على البطاقة';

  @override
  String get cardExpiry => 'تاريخ الانتهاء (MM/YY)';

  @override
  String get cardExpires => 'تنتهي في';

  @override
  String get cardCvv => 'رمز الأمان CVV';

  @override
  String get cardNumberInvalid => 'أدخل رقم بطاقة صحيحًا.';

  @override
  String get cardHolderRequired => 'أدخل الاسم المكتوب على بطاقتك.';

  @override
  String get cardExpiryInvalid => 'أدخل تاريخ انتهاء صحيحًا لم يمر بعد.';

  @override
  String get cardCvvInvalid => 'أدخل رمز الأمان الموجود على بطاقتك.';

  @override
  String get cardPreparing => 'جارٍ تجهيز الدفع الآمن…';

  @override
  String get cardPrepareFailed => 'تعذّر تجهيز الدفع بالبطاقة. حاول مرة أخرى.';

  @override
  String get cardRetryPrepare => 'تجهيز الدفع بالبطاقة';

  @override
  String get cardCheckStatus => 'التحقق من حالة الدفع';

  @override
  String get cardConfirmationPending =>
      'الدفع في انتظار التأكيد. تحقق من حالته قبل محاولة الدفع مرة أخرى.';

  @override
  String get cardSecurityNote => 'تُرسل بيانات بطاقتك مباشرة إلى باي موب.';

  @override
  String get cardSessionExpired =>
      'انتهت صلاحية جلسة الدفع. جهّز جلسة جديدة للمتابعة.';

  @override
  String get cardBankVerification => 'التحقق لدى البنك';

  @override
  String get cardBankVerificationHint =>
      'أكمل التحقق لدى البنك، ثم عُد للتحقق من حالة الدفع.';

  @override
  String get cardBankLoadFailed =>
      'تعذّر تحميل التحقق لدى البنك. عُد للتحقق من حالة الدفع.';

  @override
  String get cardPaymentReview =>
      'تم استلام الدفع، لكن الطلب يحتاج إلى مراجعة. يُرجى عدم الدفع مرة أخرى.';

  @override
  String get homeBrand => 'طبخة • Tabkha';

  @override
  String get homeSearchTooltip => 'بحث';

  @override
  String get homeOffline => 'لا يوجد اتصال، نعرض القوائم المحفوظة';

  @override
  String get homeLocationCurrent => 'موقعك الحالي';

  @override
  String get homeLocationDefault => 'القاهرة (افتراضي)';

  @override
  String get homeLocationTooltip => 'تحديث موقعي';

  @override
  String get homeNotifications => 'الإشعارات';

  @override
  String homeCartTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'السلة، $count صنف',
      many: 'السلة، $count صنفًا',
      few: 'السلة، $count أصناف',
      two: 'السلة، صنفان',
      one: 'السلة، صنف واحد',
      zero: 'السلة فارغة',
    );
    return '$_temp0';
  }

  @override
  String homeGreeting(String name) {
    return 'أهلًا $name';
  }

  @override
  String get homeGreetingNoName => 'أهلًا';

  @override
  String get homeSubtitle => 'نفسك في إيه النهارده؟';

  @override
  String get homeSearchHint => 'ابحث عن أطباق أو طباخين';

  @override
  String get homeAllFilters => 'كل الفلاتر';

  @override
  String get homeFilterDiet => 'النظام الغذائي';

  @override
  String get homeFilterAllergens => 'مسببات الحساسية';

  @override
  String get homeFilterPrice => 'السعر';

  @override
  String get homeFilterRating => 'التقييم';

  @override
  String get homeFilterDistance => 'المسافة';

  @override
  String get homeAny => 'الكل';

  @override
  String get homeDone => 'تم';

  @override
  String get homeClearFilters => 'مسح الفلاتر';

  @override
  String homeAvoidOne(String allergen) {
    return 'بدون $allergen';
  }

  @override
  String homeAvoidMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تجنب $count',
      many: 'تجنب $count',
      few: 'تجنب $count',
      two: 'تجنب اثنين',
    );
    return '$_temp0';
  }

  @override
  String get homeAvoidHint => 'إخفاء الأطباق التي تحتوي على:';

  @override
  String homePriceUpTo(String price) {
    return 'حتى $price ج.م';
  }

  @override
  String homeRatingAtLeast(String rating) {
    return '$rating★ فأعلى';
  }

  @override
  String homeDistanceWithin(String km) {
    return 'في حدود $km كم';
  }

  @override
  String get homeDietHealthy => 'صحي';

  @override
  String get homeDietVegetarian => 'نباتي';

  @override
  String get homeDietVegan => 'نباتي صرف';

  @override
  String get homeDietSpicy => 'حار';

  @override
  String get homeDietLowCarb => 'قليل الكربوهيدرات';

  @override
  String get homeAllergenGluten => 'الجلوتين';

  @override
  String get homeAllergenDairy => 'الألبان';

  @override
  String get homeAllergenNuts => 'المكسرات';

  @override
  String get homeAllergenEggs => 'البيض';

  @override
  String get homeAllergenSeafood => 'المأكولات البحرية';

  @override
  String get homeAllergenSoy => 'الصويا';

  @override
  String get homeAllergenSesame => 'السمسم';

  @override
  String get homeForYou => 'مختارات لك';

  @override
  String get homeForYouEmptyTitle => 'لا توجد اقتراحات بعد';

  @override
  String get homeForYouEmptyBody =>
      'اطلب بعض الوجبات وسنقترح عليك أطباقًا ستحبها.';

  @override
  String homePrice(String price) {
    return '$price ج.م';
  }

  @override
  String get homeCooksTitle => 'طباخون موثقون بالقرب منك';

  @override
  String get homeCooksSubtitle => 'الأقرب أولًا • نظافة مطابخ مُختبرة';

  @override
  String get homeVerified => 'موثق';

  @override
  String get homeNewCook => 'جديد';

  @override
  String homeRating(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String homeRatingLabel(String rating, int count) {
    return 'التقييم $rating من $count مراجعة';
  }

  @override
  String homeDistanceKm(String km) {
    return '$km كم';
  }

  @override
  String homeCapacity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حتى $count طلب يوميًا',
      few: 'حتى $count طلبات يوميًا',
      two: 'حتى طلبين يوميًا',
      one: 'حتى طلب واحد يوميًا',
    );
    return '$_temp0';
  }

  @override
  String get homeLoading => 'جارٍ تحميل الطباخين القريبين';

  @override
  String get homeEmptyTitle => 'لا يوجد طباخون موثقون بالقرب منك';

  @override
  String get homeEmptyBody => 'جرّب توسيع نطاق التوصيل';

  @override
  String get homeEmptyFilteredBody =>
      'لا يوجد طباخون يطابقون هذه الفلاتر. جرّب مسح بعضها.';

  @override
  String get homeWidenDistance => 'وسّع المسافة';

  @override
  String get homeErrorTitle => 'حدث خطأ ما';

  @override
  String get homeErrorBody => 'تعذّر تحميل قوائم المطابخ';

  @override
  String get homeRetry => 'حاول مرة أخرى';

  @override
  String get cookProfileTitle => 'ملف الطباخ';

  @override
  String get dishDetailsTitle => 'تفاصيل الطبق';

  @override
  String cookReviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تقييم',
      many: '$count تقييمًا',
      few: '$count تقييمات',
      two: 'تقييمان',
      one: 'تقييم واحد',
      zero: 'لا توجد تقييمات',
    );
    return '$_temp0';
  }

  @override
  String cookDistanceAway(String km) {
    return 'على بعد $km كم';
  }

  @override
  String get cookAcceptingOrders => 'يستقبل الطلبات';

  @override
  String get cookClosedToday => 'مغلق اليوم';

  @override
  String get cookCapacityTitle => 'الطاقة اليومية';

  @override
  String get cookCapacityBody => 'يُطهى طازجًا يوميًا بكميات محدودة';

  @override
  String get cookDeadlineTitle => 'آخر موعد للطلب';

  @override
  String cookDeadlineBody(String time) {
    return 'اطلب قبل $time';
  }

  @override
  String get cookClosedBody => 'مغلق اليوم، اطلب غدًا';

  @override
  String get cookDeliveryTitle => 'التوصيل والاستلام';

  @override
  String get cookDeliveryBody => 'اختر الاستلام أو التوصيل عند الدفع';

  @override
  String get cookSummaryTitle => 'ملخص التقييمات بالذكاء الاصطناعي';

  @override
  String cookSummaryFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من $count طلب موثق',
      many: 'من $count طلبًا موثقًا',
      few: 'من $count طلبات موثقة',
      two: 'من طلبين موثقين',
      one: 'من طلب موثق واحد',
    );
    return '$_temp0';
  }

  @override
  String get cookNoSummaryTitle => 'لا يوجد ملخص بعد';

  @override
  String get cookNoSummaryBody =>
      'سنلخص التقييمات بعد أن يقيّم عدد من العملاء هذا المطبخ.';

  @override
  String get cookTabMenu => 'القائمة';

  @override
  String get cookTabReviews => 'التقييمات';

  @override
  String get cookTabAbout => 'نبذة';

  @override
  String get cookMenuEmptyTitle => 'لا توجد أطباق متاحة اليوم';

  @override
  String get cookMenuEmptyBody => 'عُد غدًا.';

  @override
  String cookAddToCart(String dish) {
    return 'أضف $dish إلى السلة';
  }

  @override
  String cookAdded(String dish) {
    return 'تمت إضافة $dish إلى السلة';
  }

  @override
  String get cookAddLimit => 'وصلت إلى الحد الأقصى لهذا الطبق';

  @override
  String get cookAddFailed => 'تعذّرت إضافة الطبق. حاول مرة أخرى.';

  @override
  String cookContains(String allergen) {
    return 'يحتوي على $allergen';
  }

  @override
  String get cookReviewsEmptyTitle => 'لا توجد تقييمات بعد';

  @override
  String get cookReviewsEmptyBody => 'كن أول من يطلب ويقيّم هذا المطبخ.';

  @override
  String get cookReviewsError => 'تعذّر تحميل التقييمات.';

  @override
  String get cookCustomer => 'عميل';

  @override
  String cookStarsLabel(int rating) {
    return 'التقييم $rating من 5';
  }

  @override
  String get cookAboutBio => 'عن المطبخ';

  @override
  String get cookAboutAddress => 'موقع المطبخ';

  @override
  String get cookAboutVerified => 'مطبخ موثق من طبخة';

  @override
  String get cookAboutPledge => 'التزم بتعهد النظافة من طبخة';

  @override
  String get cookViewCart => 'عرض السلة';

  @override
  String cookViewCartLabel(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض السلة، $count صنف، $total',
      many: 'عرض السلة، $count صنفًا، $total',
      few: 'عرض السلة، $count أصناف، $total',
      two: 'عرض السلة، صنفان، $total',
      one: 'عرض السلة، صنف واحد، $total',
    );
    return '$_temp0';
  }

  @override
  String get cookUnavailableTitle => 'المطبخ غير متاح';

  @override
  String get cookUnavailableBody =>
      'هذا المطبخ لا يستقبل طلبات على طبخة حاليًا.';

  @override
  String get cookBrowseCooks => 'تصفح الطباخين';

  @override
  String get cookErrorBody => 'تعذّر تحميل هذا المطبخ';

  @override
  String get cookLoading => 'جارٍ تحميل المطبخ';

  @override
  String cookTabWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String dishServingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حصة',
      many: '$count حصة',
      few: '$count حصص',
      two: 'حصتان',
      one: 'حصة واحدة',
    );
    return '$_temp0';
  }

  @override
  String dishOpenCook(String kitchen) {
    return 'افتح $kitchen';
  }

  @override
  String get dishTags => 'التصنيفات';

  @override
  String get dishAllergenTitle => 'تنبيه مسببات الحساسية';

  @override
  String get dishAllergenBody =>
      'تحقق دائمًا من مسببات الحساسية قبل الطلب. يُحضَّر في مطبخ منزلي.';

  @override
  String get dishNoAllergens => 'لم يذكر الطباخ أي مسببات للحساسية.';

  @override
  String dishAddToCart(String total) {
    return 'أضف إلى السلة • $total';
  }

  @override
  String get dishSoldOut => 'نفدت الكمية اليوم';

  @override
  String get dishDecrease => 'إنقاص الكمية';

  @override
  String get dishIncrease => 'زيادة الكمية';

  @override
  String dishQuantity(int count) {
    return 'الكمية $count';
  }

  @override
  String dishAdded(int count, String dish) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إضافة $count × $dish إلى السلة',
      one: 'تمت إضافة $dish إلى السلة',
    );
    return '$_temp0';
  }

  @override
  String get dishUnavailableTitle => 'الطبق غير متاح';

  @override
  String get dishUnavailableBody => 'هذا الطبق غير متاح للطلب حاليًا.';

  @override
  String get dishErrorBody => 'تعذّر تحميل هذا الطبق';

  @override
  String get dishLoading => 'جارٍ تحميل الطبق';

  @override
  String get adminBrand => 'إدارة طبخة';

  @override
  String get adminNavApplications => 'الطلبات';

  @override
  String get adminNavVendors => 'المطابخ';

  @override
  String get adminNavPromoCodes => 'أكواد الخصم';

  @override
  String get adminQueueSubtitle => 'راجع المطابخ المنزلية وتفاصيل سلامة الغذاء';

  @override
  String get adminSearchHint => 'ابحث باسم المتقدم أو المطبخ';

  @override
  String get adminTabPending => 'قيد المراجعة';

  @override
  String get adminTabApproved => 'مقبولة';

  @override
  String get adminTabRejected => 'مرفوضة';

  @override
  String get adminStatusPending => 'قيد المراجعة';

  @override
  String get adminStatusVerified => 'مقبول';

  @override
  String get adminStatusRejected => 'مرفوض';

  @override
  String get adminStatusSuspended => 'موقوف';

  @override
  String adminDishCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طبق',
      many: '$count طبقًا',
      few: '$count أطباق',
      two: 'طبقان',
      one: 'طبق واحد',
      zero: 'لا توجد أطباق بعد',
    );
    return '$_temp0';
  }

  @override
  String get adminIdUploaded => 'تم رفع الهوية';

  @override
  String get adminIdMissing => 'لا توجد صورة هوية';

  @override
  String get adminUnknownApplicant => 'متقدم غير معروف';

  @override
  String get adminEmptyPendingTitle => 'لا توجد طلبات قيد المراجعة';

  @override
  String get adminEmptyPendingBody =>
      'لا يوجد جديد! تمت مراجعة كل طلبات المطابخ.';

  @override
  String get adminViewApproved => 'عرض المطابخ المقبولة';

  @override
  String get adminEmptyApproved => 'لا توجد مطابخ مقبولة بعد';

  @override
  String get adminEmptyRejected => 'لا توجد طلبات مرفوضة';

  @override
  String adminNoResults(String query) {
    return 'لا توجد طلبات تطابق “$query”';
  }

  @override
  String get adminErrorBody => 'تعذّر تحميل الطلبات';

  @override
  String get adminLoading => 'جارٍ تحميل الطلبات';

  @override
  String get adminReviewTitle => 'مراجعة الطلب';

  @override
  String get adminApplicant => 'بيانات المتقدم';

  @override
  String get adminKitchenAddress => 'عنوان المطبخ';

  @override
  String get adminIdTitle => 'بطاقة الرقم القومي';

  @override
  String get adminIdPrivate => 'مستند خاص';

  @override
  String get adminIdTapToReveal => 'اضغط لعرض صورة الهوية';

  @override
  String get adminIdHide => 'إخفاء صورة الهوية';

  @override
  String get adminIdUnavailable => 'صورة الهوية غير متاحة';

  @override
  String get adminIdUnavailableBody =>
      'تعذّر تحميلها. اطلب من الطباخ رفعها مرة أخرى إذا لزم الأمر.';

  @override
  String get adminIdNone => 'لم يتم رفع صورة الهوية';

  @override
  String get adminKitchenPhotos => 'صور المطبخ';

  @override
  String get adminNoKitchenPhotos => 'لم يتم رفع صور للمطبخ';

  @override
  String get adminPledgeTitle => 'تعهد النظافة';

  @override
  String get adminPledgeSigned => 'وافق الطباخ على تعهد النظافة';

  @override
  String get adminPledgeMissing => 'لم يوافق الطباخ على تعهد النظافة';

  @override
  String get adminReasonLabel => 'السبب (مطلوب عند الرفض)';

  @override
  String get adminReasonHint =>
      'مثال: صورة الهوية غير واضحة. يُرجى رفع صورة واضحة.';

  @override
  String get adminApprove => 'قبول';

  @override
  String get adminReject => 'رفض';

  @override
  String get adminCancel => 'إلغاء';

  @override
  String adminApproveConfirmTitle(String kitchen) {
    return 'قبول $kitchen؟';
  }

  @override
  String get adminApproveConfirmBody =>
      'سيظهر المطبخ وأطباقه للعملاء، وسيتم إخطار الطباخ.';

  @override
  String adminRejectConfirmTitle(String kitchen) {
    return 'رفض $kitchen؟';
  }

  @override
  String get adminRejectConfirmBody =>
      'سيتم إخطار الطباخ بالسبب ويمكنه إعادة التقديم.';

  @override
  String adminApproved(String kitchen) {
    return 'تم قبول $kitchen';
  }

  @override
  String adminRejected(String kitchen) {
    return 'تم رفض $kitchen';
  }

  @override
  String get adminActionFailed => 'تعذّر حفظ القرار. حاول مرة أخرى.';

  @override
  String get adminRejectionReason => 'سبب الرفض';

  @override
  String get adminNotFoundTitle => 'الطلب غير موجود';

  @override
  String get adminNotFoundBody => 'ربما تمت إزالته.';

  @override
  String get adminBackToQueue => 'العودة إلى الطلبات';

  @override
  String get adminReviewError => 'تعذّر تحميل هذا الطلب';

  @override
  String get adminVendorsTitle => 'المطابخ';

  @override
  String get adminVendorsSubtitle => 'الطباخون المنزليون على طبخة';

  @override
  String adminActiveCooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طباخ نشط',
      many: '$count طباخًا نشطًا',
      few: '$count طباخين نشطين',
      two: 'طباخان نشطان',
      one: 'طباخ نشط واحد',
      zero: 'لا يوجد طباخون نشطون',
    );
    return '$_temp0';
  }

  @override
  String get adminVendorsSearchHint => 'ابحث عن المطابخ بالاسم أو المنطقة';

  @override
  String get adminTabAll => 'الكل';

  @override
  String get adminTabVerified => 'موثقة';

  @override
  String get adminTabSuspended => 'موقوفة';

  @override
  String get adminVendorsEmptyAll => 'لا توجد مطابخ بعد';

  @override
  String get adminVendorsEmptyVerified => 'لا توجد مطابخ موثقة';

  @override
  String get adminVendorsEmptySuspended => 'لا توجد مطابخ موقوفة';

  @override
  String adminVendorsNoResults(String query) {
    return 'لا توجد مطابخ تطابق “$query”';
  }

  @override
  String get adminVendorsError => 'تعذّر تحميل المطابخ';

  @override
  String get adminVendorsLoading => 'جارٍ تحميل المطابخ';

  @override
  String adminCookId(String id) {
    return 'رقم الطباخ: $id';
  }

  @override
  String get adminRating => 'التقييم';

  @override
  String get adminCapacity => 'الطاقة';

  @override
  String get adminCutoff => 'آخر موعد للطلب';

  @override
  String adminShowDetails(String kitchen) {
    return 'عرض تفاصيل $kitchen';
  }

  @override
  String adminHideDetails(String kitchen) {
    return 'إخفاء تفاصيل $kitchen';
  }

  @override
  String get adminSuspend => 'إيقاف المطبخ';

  @override
  String get adminReinstate => 'إعادة تفعيل المطبخ';

  @override
  String adminSuspendConfirmTitle(String kitchen) {
    return 'إيقاف $kitchen؟';
  }

  @override
  String get adminSuspendConfirmBody =>
      'سيتم إخفاء المطبخ وأطباقه عن العملاء وإخطار الطباخ. يمكنك إعادة تفعيله لاحقًا.';

  @override
  String adminReinstateConfirmTitle(String kitchen) {
    return 'إعادة تفعيل $kitchen؟';
  }

  @override
  String get adminReinstateConfirmBody =>
      'سيظهر المطبخ وأطباقه للعملاء مرة أخرى وسيتم إخطار الطباخ.';

  @override
  String adminSuspended(String kitchen) {
    return 'تم إيقاف $kitchen';
  }

  @override
  String adminReinstated(String kitchen) {
    return 'تمت إعادة تفعيل $kitchen';
  }

  @override
  String get adminPromoSubtitle => 'قسائم خصم لعملاء طبخة';

  @override
  String get adminPromoCreateTooltip => 'إنشاء كود خصم';

  @override
  String get adminPromoLive => 'القسائم الفعالة';

  @override
  String adminPromoOfTotal(int total) {
    return 'من $total';
  }

  @override
  String get adminPromoRedeemed => 'المستخدمة';

  @override
  String get adminPromoOrders => 'طلبات';

  @override
  String get adminPromoSearchHint => 'ابحث بالكود';

  @override
  String get adminPromoFilterActive => 'فعالة';

  @override
  String get adminPromoFilterInactive => 'غير فعالة';

  @override
  String get adminPromoActive => 'فعال';

  @override
  String get adminPromoInactive => 'غير فعال';

  @override
  String get adminPromoExhausted => 'مستنفد';

  @override
  String adminPromoPercentOff(int percent) {
    return 'خصم $percent%';
  }

  @override
  String adminPromoUsesLeft(int left, int max) {
    return 'الاستخدامات المتبقية: $left من $max';
  }

  @override
  String adminPromoRedeemedPct(int percent) {
    return 'تم استخدام $percent%';
  }

  @override
  String adminPromoToggleLabel(String code) {
    return '$code فعال';
  }

  @override
  String adminPromoEdit(String code) {
    return 'تعديل $code';
  }

  @override
  String get adminPromoEmptyTitle => 'لا توجد أكواد خصم بعد';

  @override
  String get adminPromoEmptyBody =>
      'أنشئ أول قسيمة خصم للترحيب بالعملاء الجدد.';

  @override
  String get adminPromoCreateVoucher => 'إنشاء قسيمة';

  @override
  String get adminPromoEmptyFilter => 'لا توجد أكواد في هذه القائمة';

  @override
  String adminPromoNoResults(String query) {
    return 'لا توجد أكواد تطابق “$query”';
  }

  @override
  String get adminPromoError => 'تعذّر تحميل أكواد الخصم';

  @override
  String get adminPromoLoading => 'جارٍ تحميل أكواد الخصم';

  @override
  String get adminPromoCreateTitle => 'إنشاء كود خصم';

  @override
  String get adminPromoCreateSubtitle => 'أنشئ قسيمة خصم';

  @override
  String get adminPromoEditSubtitle => 'لا يمكن تغيير الكود نفسه.';

  @override
  String get adminPromoCodeLabel => 'كود الخصم';

  @override
  String get adminPromoCodeHint => 'مثال: SUMMER20';

  @override
  String get adminPromoPercentLabel => 'نسبة الخصم';

  @override
  String get adminPromoPercentHint => '1–100';

  @override
  String get adminPromoMaxUsesLabel => 'الحد الأقصى للاستخدام';

  @override
  String get adminPromoMaxUsesHint => 'مثال: 150';

  @override
  String adminPromoUsedSoFar(int count) {
    return 'المستخدم حتى الآن: $count';
  }

  @override
  String get adminPromoCreateButton => 'إنشاء الكود';

  @override
  String get adminPromoSave => 'حفظ التغييرات';

  @override
  String get adminPromoErrCodeRequired => 'أدخل كودًا';

  @override
  String get adminPromoErrCodeFormat =>
      'استخدم من 3 إلى 20 حرفًا أو رقمًا بدون مسافات';

  @override
  String get adminPromoErrCodeTaken => 'هذا الكود موجود بالفعل';

  @override
  String get adminPromoErrPercent => 'أدخل رقمًا صحيحًا من 1 إلى 100';

  @override
  String get adminPromoErrMaxUses => 'أدخل رقمًا صحيحًا من 1 إلى 100,000';

  @override
  String adminPromoErrBelowUsed(int count) {
    return 'لا يمكن أن يقل عن $count استخدامًا حتى الآن';
  }

  @override
  String adminPromoCreated(String code) {
    return 'تم إنشاء $code';
  }

  @override
  String adminPromoSaved(String code) {
    return 'تم حفظ $code';
  }

  @override
  String adminPromoActivated(String code) {
    return 'تم تفعيل $code';
  }

  @override
  String adminPromoDeactivated(String code) {
    return 'تم إيقاف $code';
  }

  @override
  String get cookOrdersKitchenLabel => 'مطبخ طبخة';

  @override
  String get cookOrdersTitle => 'الطلبات';

  @override
  String get cookOrdersDishes => 'الأطباق';

  @override
  String get cookOrdersVerified => 'مطبخ موثّق';

  @override
  String get cookOrdersNew => 'جديدة';

  @override
  String get cookOrdersActive => 'جارية';

  @override
  String get cookOrdersDone => 'منتهية';

  @override
  String get cookOrdersNewHint =>
      'طلب جديد لأكل بيتي! راجع الطلب لقبوله أو رفضه.';

  @override
  String get cookOrdersEmptyNew => 'لا توجد طلبات جديدة بعد';

  @override
  String get cookOrdersEmptyActive => 'لا توجد طلبات جارية';

  @override
  String get cookOrdersEmptyDone => 'لا توجد طلبات منتهية بعد';

  @override
  String get cookOrdersEmptyHint =>
      'تظهر الطلبات هنا تلقائيًا عند استلامها وإكمالها في مطبخك.';

  @override
  String get cookOrdersLoadError =>
      'تعذّر تحميل الطلبات مباشرة. تحقّق من الاتصال وحاول مجددًا.';

  @override
  String get cookOrdersRetry => 'إعادة المحاولة';

  @override
  String get cookOrdersViewOrders => 'عرض الطلبات';

  @override
  String get cookOrdersAddDish => 'إضافة طبق';

  @override
  String cookOrdersGreeting(String name) {
    return 'أهلًا، $name';
  }

  @override
  String cookOrdersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب جديد بانتظارك',
      many: '$count طلبًا جديدًا بانتظارك',
      few: '$count طلبات جديدة بانتظارك',
      two: 'طلبان جديدان بانتظارك',
      one: 'طلب جديد بانتظارك',
      zero: 'لا توجد طلبات جديدة بانتظارك',
    );
    return '$_temp0';
  }

  @override
  String cookOrdersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب قيد التجهيز',
      many: '$count طلبًا قيد التجهيز',
      few: '$count طلبات قيد التجهيز',
      two: 'طلبان قيد التجهيز',
      one: 'طلب قيد التجهيز',
      zero: 'لا توجد طلبات قيد التجهيز',
    );
    return '$_temp0';
  }

  @override
  String cookOrderNumber(String id) {
    return 'الطلب #$id';
  }

  @override
  String get cookOrderDetailsTitle => 'تفاصيل الطلب';

  @override
  String get cookOrderPlaced => 'جديد';

  @override
  String get cookOrderAccepted => 'مقبول';

  @override
  String get cookOrderPreparing => 'قيد التجهيز';

  @override
  String get cookOrderReady => 'جاهز';

  @override
  String get cookOrderOutForDelivery => 'في الطريق للتوصيل';

  @override
  String get cookOrderPickedUp => 'تم الاستلام';

  @override
  String get cookOrderDelivered => 'تم التسليم';

  @override
  String get cookOrderRated => 'تم التقييم';

  @override
  String get cookOrderRejected => 'مرفوض';

  @override
  String get cookOrderCancelled => 'ملغي';

  @override
  String get cookOrderAccept => 'قبول';

  @override
  String get cookOrderReject => 'رفض';

  @override
  String get cookOrderStartPreparing => 'بدء التجهيز';

  @override
  String get cookOrderMarkReady => 'الطلب جاهز';

  @override
  String get cookOrderDispatch => 'بدء التوصيل';

  @override
  String get cookOrderPickUp => 'تأكيد الاستلام';

  @override
  String get cookOrderMarkDelivered => 'تأكيد التسليم';

  @override
  String get cookOrderUpdating => 'جارٍ تحديث الطلب…';

  @override
  String get cookOrderNetworkError =>
      'تعذّر تحديث الطلب. تحقّق من الاتصال ثم حاول مجددًا.';

  @override
  String get cookOrderStaleError =>
      'تغيّر هذا الطلب. راجع حالته الحالية قبل المحاولة مجددًا.';

  @override
  String get cookOrderPermissionError =>
      'يلزم حساب مطبخ موثّق لإدارة هذه الطلبات.';

  @override
  String get cookOrderMissing =>
      'لم يتم العثور على الطلب أو أنه غير متاح لمطبخك.';

  @override
  String get cookOrderUpdateError => 'تعذّر تحديث الطلب. حاول مجددًا.';

  @override
  String cookOrderRejectTitle(String id) {
    return 'رفض الطلب #$id؟';
  }

  @override
  String get cookOrderRejectBody =>
      'ستتغير حالة الطلب إلى مرفوض. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get cookOrderRejectCardNote =>
      'رفض الطلب لا يُعيد المبلغ المدفوع بالبطاقة تلقائيًا.';

  @override
  String get cookOrderKeep => 'الاحتفاظ بالطلب';

  @override
  String get cookOrderDelivery => 'توصيل من المطبخ';

  @override
  String get cookOrderPickup => 'استلام من المطبخ';

  @override
  String get cookOrderCardPayment => 'مدفوع إلكترونيًا';

  @override
  String get cookOrderCashPayment => 'الدفع نقدًا عند التسليم';

  @override
  String get cookOrderTotal => 'إجمالي الطلب';

  @override
  String get cookOrderViewDetails => 'عرض التفاصيل';

  @override
  String get cookOrderItemsTitle => 'الأطباق المطلوبة';

  @override
  String get cookOrderSubtotal => 'إجمالي الأطباق';

  @override
  String cookOrderPromo(String code) {
    return 'كود الخصم: $code';
  }

  @override
  String get cookOrderCommission => 'عمولة المنصة';

  @override
  String get cookOrderTimeline => 'مراحل تجهيز الطلب';

  @override
  String get cookOrderFinished =>
      'انتهى هذا الطلب. لا توجد إجراءات أخرى متاحة.';

  @override
  String get trackingTitle => 'تتبّع الطلب';

  @override
  String get trackingTrackOrder => 'تتبّع الطلب';

  @override
  String get trackingUpdates => 'تتحدّث الحالة تلقائيًا';

  @override
  String get trackingLargeText => 'النص الكبير مفعّل';

  @override
  String get trackingDetails => 'تفاصيل الطلب';

  @override
  String get trackingDelivery => 'توصيل من المطبخ';

  @override
  String get trackingPickup => 'استلام من المطبخ';

  @override
  String get trackingPaidOnline => 'مدفوع إلكترونيًا';

  @override
  String get trackingCash => 'الدفع نقدًا عند التسليم';

  @override
  String get trackingTotal => 'الإجمالي';

  @override
  String get trackingCancelHint => 'يمكنك إلغاء الطلب فقط قبل أن يقبله المطبخ.';

  @override
  String get trackingFindCooks => 'تصفّح المطابخ';

  @override
  String get trackingUnavailable =>
      'لم يتم العثور على الطلب أو أنه غير متاح لحسابك.';

  @override
  String get trackingLoadError =>
      'تعذّر تحميل طلبك. تحقّق من الاتصال وحاول مجددًا.';

  @override
  String get trackingRetry => 'إعادة المحاولة';

  @override
  String get trackingBackHome => 'العودة للرئيسية';

  @override
  String get trackingCancelTitle => 'إلغاء هذا الطلب؟';

  @override
  String get trackingCancelBody =>
      'سنلغي طلبك إذا لم يقبله المطبخ بعد. لا يمكن التراجع عن الإلغاء.';

  @override
  String get trackingCardRefundNote =>
      'إلغاء الطلب أو رفضه لا يُعيد المبلغ المدفوع بالبطاقة تلقائيًا.';

  @override
  String get trackingKeepOrder => 'الاحتفاظ بطلبي';

  @override
  String get trackingCancel => 'إلغاء الطلب';

  @override
  String get trackingCancelling => 'جارٍ الإلغاء…';

  @override
  String get trackingNetworkError =>
      'تعذّر إلغاء طلبك. تحقّق من الاتصال ثم حاول مجددًا.';

  @override
  String get trackingStaleError =>
      'تغيّر طلبك. الإلغاء متاح فقط قبل أن يقبله المطبخ.';

  @override
  String get trackingCancelError => 'تعذّر إلغاء طلبك. حاول مجددًا.';

  @override
  String get trackingKitchen => 'المطبخ';

  @override
  String get trackingViewKitchen => 'عرض المطبخ';

  @override
  String get trackingPlacedHint => 'طلبك بانتظار قبول المطبخ.';

  @override
  String get trackingAcceptedHint => 'قبل المطبخ طلبك.';

  @override
  String get trackingPreparingHint => 'المطبخ يجهّز وجبتك.';

  @override
  String get trackingReadyPickupHint => 'وجبتك جاهزة للاستلام من المطبخ.';

  @override
  String get trackingReadyDeliveryHint =>
      'وجبتك جاهزة وبانتظار خروجها للتوصيل.';

  @override
  String get trackingDeliveryHint => 'طلبك في الطريق إليك.';

  @override
  String get trackingPickedUpHint => 'تم استلام طلبك من المطبخ.';

  @override
  String get trackingDeliveredHint =>
      'اكتمل طلبك. شكرًا لاختيارك الأكل البيتي.';

  @override
  String get trackingRejectedHint => 'لم يتمكّن المطبخ من قبول هذا الطلب.';

  @override
  String get trackingCancelledHint => 'تم إلغاء هذا الطلب.';

  @override
  String get trackingRejectedTitle => 'لم يتم قبول الطلب';

  @override
  String get trackingEnjoyMeal => 'بالهنا والشفا!';

  @override
  String trackingDeliveredAt(String time) {
    return 'تم التسليم في $time';
  }

  @override
  String get trackingNoCashDue => 'لا يوجد مبلغ نقدي مستحق لهذا الطلب.';

  @override
  String get trackingHistory => 'مراحل الطلب';

  @override
  String get trackingProgress => 'حالة الطلب';

  @override
  String get trackingCurrentStage => 'المرحلة الحالية';

  @override
  String get trackingActiveLoadError => 'تعذّر تحميل طلباتك الجارية.';

  @override
  String get trackingActiveTitle => 'طلبك الجاري';

  @override
  String get mockCheckoutTitle => 'دفع تجريبي';

  @override
  String get mockCheckoutBody =>
      'تُحفظ الطلبات على هذا الجهاز فقط. الدفع النقدي والبطاقة محاكاة، ولا يتم تحصيل أي مبلغ.';

  @override
  String get mockReloadOrders => 'إعادة تحميل الطلبات التجريبية';

  @override
  String get mockReloadSuccess =>
      'تم تحميل الطلبات التجريبية مع الاحتفاظ بطلباتك الأخرى.';

  @override
  String get mockReloadError => 'تعذّر تحميل الطلبات التجريبية. حاول مجددًا.';

  @override
  String get cookOrderAuthError =>
      'تعذّر التحقّق من تسجيل الدخول لطلب التحديث. سجّل الدخول مجددًا وحاول مرة أخرى.';

  @override
  String get cookOrderActionPermissionError =>
      'لا يمكن لهذا الحساب تحديث الطلب. تحقّق من تسجيل الدخول بحساب المطبخ الموثّق صاحب الطلب.';

  @override
  String get homeDietDessert => 'حلويات';

  @override
  String get homePersonalize => 'تخصيص';

  @override
  String get filtersTitle => 'الفلاتر';

  @override
  String filtersActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فلتر',
      many: '$count فلترًا',
      few: '$count فلاتر',
      two: 'فلتران',
      one: 'فلتر واحد',
      zero: 'لا شيء مفعّل',
    );
    return '$_temp0';
  }

  @override
  String get filtersReset => 'إعادة ضبط';

  @override
  String get filtersExclude => 'استبعاد مسببات الحساسية';

  @override
  String filtersExcluded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مستبعد',
      many: '$count مستبعدًا',
      few: '$count مستبعدة',
      two: 'مستبعدان',
      one: 'مستبعد واحد',
    );
    return '$_temp0';
  }

  @override
  String get filtersPriceAny => 'أي سعر';

  @override
  String filtersPriceFrom(String min) {
    return 'من $min ج.م';
  }

  @override
  String filtersPriceBetween(String min, String max) {
    return 'من $min إلى $max ج.م';
  }

  @override
  String filtersPriceMaxEnd(String price) {
    return '+$price ج.م';
  }

  @override
  String get filtersMinRating => 'الحد الأدنى للتقييم';

  @override
  String get filtersRatingAny => 'أي تقييم';

  @override
  String filtersRatingAtLeast(String rating) {
    return '$rating فأكثر';
  }

  @override
  String filtersStarLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نجمة فأكثر',
      few: '$count نجوم فأكثر',
      two: 'نجمتان فأكثر',
      one: 'نجمة واحدة فأكثر',
    );
    return '$_temp0';
  }

  @override
  String get filtersMaxDistance => 'أقصى مسافة';

  @override
  String filtersShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض $count نتيجة',
      many: 'عرض $count نتيجة',
      few: 'عرض $count نتائج',
      two: 'عرض نتيجتين',
      one: 'عرض نتيجة واحدة',
      zero: 'لا توجد نتائج',
    );
    return '$_temp0';
  }

  @override
  String get filtersMyPreferences => 'تفضيلاتي الغذائية';

  @override
  String get searchTitle => 'البحث والفلاتر';

  @override
  String get searchClear => 'مسح البحث';

  @override
  String get searchTabDishes => 'الأطباق';

  @override
  String get searchTabCooks => 'الطباخون';

  @override
  String searchFiltersButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الفلاتر ($count)',
      zero: 'الفلاتر',
    );
    return '$_temp0';
  }

  @override
  String searchSort(String order) {
    return 'الترتيب: $order';
  }

  @override
  String get searchSortNearest => 'الأقرب';

  @override
  String get searchSortRating => 'الأعلى تقييمًا';

  @override
  String get searchSortPrice => 'الأقل سعرًا';

  @override
  String get searchMatchesTaste => 'يناسب ذوقك';

  @override
  String get searchEmptyTitle => 'لا توجد نتائج';

  @override
  String get searchEmptyBody => 'جرّب كلمة أخرى أو أعد ضبط الفلاتر.';

  @override
  String get searchError => 'تعذّر البحث الآن';

  @override
  String get searchLoading => 'جارٍ البحث';

  @override
  String searchResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      many: '$count نتيجة',
      few: '$count نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
      zero: 'لا توجد نتائج',
    );
    return '$_temp0';
  }

  @override
  String get prefsTitle => 'التفضيلات الغذائية';

  @override
  String get prefsHeaderBadge => 'مخصص لك';

  @override
  String get prefsHeaderTitle => 'خصّص مائدتك';

  @override
  String get prefsHeaderBody =>
      'نستخدم هذه التفضيلات لتخصيص اختياراتك وتصفية الأطباق الموثقة بما يناسبك.';

  @override
  String get prefsPreferTitle => 'أفضّل';

  @override
  String get prefsPreferBody =>
      'اختر الأطباق التي تشتهيها كثيرًا. تُستخدم لتخصيص الاختيارات فقط.';

  @override
  String prefsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اختيار',
      many: '$count اختيارًا',
      few: '$count اختيارات',
      two: 'اختياران',
      one: 'اختيار واحد',
      zero: 'لم يتم الاختيار',
    );
    return '$_temp0';
  }

  @override
  String get prefsAvoidTitle => 'تجنّب مسببات الحساسية';

  @override
  String get prefsAvoidBody => 'تُخفى الأطباق التي تحتوي عليها.';

  @override
  String prefsFlagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count محدد',
      many: '$count محددًا',
      few: '$count محددة',
      two: 'اثنان محددان',
      one: 'واحد محدد',
      zero: 'لا شيء',
    );
    return '$_temp0';
  }

  @override
  String get prefsBudgetTitle => 'الميزانية لكل وجبة';

  @override
  String get prefsBudgetBody => 'تُعرض الأطباق ضمن هذا النطاق السعري.';

  @override
  String get prefsDistanceTitle => 'المسافة التي أقطعها';

  @override
  String get prefsDistanceBody => 'يُخفى الطباخون الأبعد افتراضيًا.';

  @override
  String get prefsSave => 'حفظ التفضيلات';

  @override
  String get prefsSaved => 'تم حفظ التفضيلات';

  @override
  String get prefsSaveFailed => 'تعذّر حفظ تفضيلاتك. حاول مرة أخرى.';

  @override
  String get prefsLoadError => 'تعذّر تحميل تفضيلاتك';

  @override
  String get prefsLoading => 'جارٍ تحميل التفضيلات';

  @override
  String get rateTitle => 'تقييم الطلب';

  @override
  String rateOrderNumber(String number) {
    return 'طلب رقم $number';
  }

  @override
  String rateItems(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف ($names)',
      many: '$count صنفًا ($names)',
      few: '$count أصناف ($names)',
      two: 'صنفان ($names)',
      one: 'صنف واحد ($names)',
    );
    return '$_temp0';
  }

  @override
  String rateDeliveredAt(String when) {
    return 'تم التوصيل $when';
  }

  @override
  String get rateQuestion => 'كيف كانت وجبتك؟';

  @override
  String rateStar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نجمة',
      few: '$count نجوم',
      two: 'نجمتان',
      one: 'نجمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rateLabel1 => 'سيئ';

  @override
  String get rateLabel2 => 'مقبول';

  @override
  String get rateLabel3 => 'جيد';

  @override
  String get rateLabel4 => 'جيد جدًا';

  @override
  String get rateLabel5 => 'ممتاز';

  @override
  String rateLabelWithScore(String label, int rating) {
    return '$label ($rating/5)';
  }

  @override
  String get rateTapToRate => 'اضغط على نجمة للتقييم';

  @override
  String get rateLikedMost => 'ما الذي أعجبك أكثر؟';

  @override
  String get rateChipTasty => 'لذيذ';

  @override
  String get rateChipOnTime => 'في الموعد';

  @override
  String get rateChipGoodPortion => 'كمية مناسبة';

  @override
  String get rateChipFresh => 'طازج';

  @override
  String get rateChipWellPacked => 'تغليف جيد';

  @override
  String get rateCommentLabel => 'أخبر الآخرين عن وجبتك...';

  @override
  String get rateCommentHint => 'ما الذي أعجبك؟ وهل هناك ما يمكن تحسينه؟';

  @override
  String get ratePublic => 'تقييم علني';

  @override
  String rateHelps(String cook) {
    return 'تقييمك الصادق يساعد $cook وجيرانك.';
  }

  @override
  String get rateSubmit => 'إرسال التقييم';

  @override
  String get rateSubmitFailed => 'تعذّر إرسال تقييمك. حاول مرة أخرى.';

  @override
  String get rateThanksTitle => 'شكرًا على تقييمك!';

  @override
  String get rateThanksBody => 'تم نشر تقييمك ويساعد مجتمع طبخة على النمو.';

  @override
  String get rateBackToOrder => 'العودة إلى الطلب';

  @override
  String get rateReviewedTitle => 'لقد قيّمت هذا الطلب';

  @override
  String get rateNotDeliveredTitle => 'لا يمكن التقييم بعد';

  @override
  String get rateNotDeliveredBody => 'يمكنك تقييم هذا الطلب بعد توصيله.';

  @override
  String get rateNotYoursTitle => 'الطلب غير متاح';

  @override
  String get rateNotYoursBody => 'يمكنك تقييم طلباتك فقط.';

  @override
  String get rateLoadError => 'تعذّر تحميل هذا الطلب';

  @override
  String get rateLoading => 'جارٍ تحميل الطلب';

  @override
  String get rateThisOrder => 'قيّم هذا الطلب';

  @override
  String get rateYouRated => 'لقد قيّمت هذا الطلب';

  @override
  String get rateView => 'عرض';

  @override
  String get dishChangePhoto => 'تغيير الصورة';

  @override
  String get onboardingLocationTitle => 'حدّد موقع مطبخك';

  @override
  String get onboardingLocationSub =>
      'اضغط على الخريطة لوضع دبوس على مطبخك. سيجدك العملاء ضمن 10 كم.';

  @override
  String get onboardingLocationHint => 'اضغط على الخريطة لوضع الدبوس';

  @override
  String get onboardingLocationUse => 'استخدم موقعي الحالي';

  @override
  String get onboardingLocationFinding => 'جارٍ البحث عن العنوان…';

  @override
  String onboardingLocationPinned(String lat, String lng) {
    return 'الموقع المحدد ($lat، $lng)';
  }

  @override
  String get onboardingLocationAddressLabel => 'عنوان مطبخك';

  @override
  String get onboardingLocationUnavailable =>
      'تعذّر تحديد موقعك. فعّل الموقع في هاتفك أو اضغط على الخريطة.';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get darkModeSub => 'أريح للعين في الإضاءة المنخفضة.';

  @override
  String mapFartherLegend(int km) {
    return 'الدبابيس الرمادية أبعد من $km كم';
  }
}
