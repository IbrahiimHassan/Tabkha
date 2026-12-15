// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get notificationView => 'View';

  @override
  String get appName => 'Tabkha';

  @override
  String get appNameAr => 'طبخة';

  @override
  String get tagline => 'List a dish in 30 seconds.\nEat like someone\'s home.';

  @override
  String get largeText => 'Large text';

  @override
  String get logout => 'Log out';

  @override
  String get or => 'or';

  @override
  String get loginTitle => 'User Login';

  @override
  String get loginSubtitle => 'Log in to order or manage your kitchen';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get emailHint => 'name@domain.com';

  @override
  String get errNoAccountForEmail => 'There is no account with this email.';

  @override
  String get passwordLabel => 'Password';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get loginButton => 'Log in';

  @override
  String get createNewAccount => 'Create a new account';

  @override
  String get trustBadge => 'Encrypted & Verified Local Marketplace';

  @override
  String get createAccountTitle => 'Create Account';

  @override
  String get createAccountSubtitle =>
      'Join Egypt\'s verified home cook community';

  @override
  String get iWantTo => 'I want to...';

  @override
  String get safeVerified => 'Safe & Verified';

  @override
  String get roleCustomerTitle => 'Order food';

  @override
  String get roleCustomerSub => 'Find verified home cooks near me';

  @override
  String get roleCookTitle => 'Sell my cooking';

  @override
  String get roleCookSub => 'Open my home kitchen';

  @override
  String get roleCannotChange => 'This choice cannot be changed later.';

  @override
  String get fullName => 'Full name';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get homeCookingTitle => 'Real Home Cooking';

  @override
  String get homeCookingSub => 'Crafted with care across Cairo & Giza';

  @override
  String get agreeTerms => 'I agree to the Terms of Service and Privacy Policy';

  @override
  String get createAccountButton => 'Create account';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get logIn => 'Log in';

  @override
  String get forgotTitle => 'Forgot Password';

  @override
  String get forgotSubtitle =>
      'Enter your email and we will send you a link to reset it.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get linkSentTitle => 'Link sent. Check your inbox.';

  @override
  String linkSentBody(String email) {
    return 'We sent a password reset link to $email. Check your spam folder if you don\'t see it.';
  }

  @override
  String get needHelp =>
      'Need help? Reach out to your local Tabkha kitchen host support anytime.';

  @override
  String get backToLogin => 'Back to log in';

  @override
  String get emailRequired => 'Please enter your email';

  @override
  String get emailInvalid => 'Enter a valid email address';

  @override
  String get passwordRequired => 'Please enter your password';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get nameRequired => 'Please enter your name';

  @override
  String get phoneRequired => 'Please enter your phone number';

  @override
  String get phoneInvalid => 'Enter a valid phone number';

  @override
  String get roleRequired => 'Please choose how you will use Tabkha';

  @override
  String get roleNotAllowed => 'This role cannot be chosen';

  @override
  String get confirmMismatch => 'Passwords do not match';

  @override
  String get termsRequired => 'Please accept the terms to continue';

  @override
  String get errEmailInUse => 'An account with this email already exists';

  @override
  String get errInvalidCredentials => 'Incorrect email or password';

  @override
  String get errTooManyRequests => 'Too many attempts. Try again later';

  @override
  String get errNetwork => 'No connection. Check your internet and try again';

  @override
  String get errGeneric => 'Something went wrong. Please try again';

  @override
  String get customerHomeTitle => 'Home';

  @override
  String get cookDashboardTitle => 'Cook dashboard';

  @override
  String get underReviewTitle => 'Your application is under review';

  @override
  String get rejectedTitle => 'Your application was rejected';

  @override
  String get suspendedTitle => 'Your kitchen is suspended';

  @override
  String get onboardingTitle => 'Set up your kitchen';

  @override
  String get adminQueueTitle => 'Applications';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSection => 'Language';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get largeTextMode => 'Large text mode';

  @override
  String get largeTextSub => 'Makes text bigger and easier to read';

  @override
  String get accountSection => 'Account';

  @override
  String get aboutSection => 'About';

  @override
  String get termsPrivacy => 'Terms and Privacy Policy';

  @override
  String get aboutTabkha => 'About Tabkha';

  @override
  String get aboutBody =>
      'Tabkha connects verified home cooks with people who want home-style meals.';

  @override
  String get versionLabel => 'Version';

  @override
  String get termsComingSoon =>
      'The Terms and Privacy Policy will be published before launch.';

  @override
  String get close => 'Close';

  @override
  String get logoutTitle => 'Log out?';

  @override
  String get logoutBody => 'You will need to log in again to use Tabkha.';

  @override
  String get cancel => 'Cancel';

  @override
  String get statusSubmitted => 'Submitted';

  @override
  String get statusInReview => 'Under review';

  @override
  String get statusApproved => 'Approved';

  @override
  String get underReviewBody =>
      'We are checking your details. This usually takes one to two days.';

  @override
  String get underReviewNote =>
      'We will notify you as soon as the review is finished.';

  @override
  String get rejectedBody =>
      'Your application needs changes before we can approve it.';

  @override
  String get rejectionReasonLabel => 'Reason from the admin';

  @override
  String get noReasonGiven => 'No reason was provided.';

  @override
  String get editResubmit => 'Edit and resubmit';

  @override
  String get suspendedBody =>
      'Your kitchen is suspended and cannot receive orders. Your information is read-only.';

  @override
  String get suspendedHelp =>
      'Think this is a mistake? Contact Tabkha support.';

  @override
  String get readOnlyBadge => 'Read-only';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get cartTitle => 'Your Cart';

  @override
  String get cartCurrency => 'EGP';

  @override
  String get cartVerified => 'Verified';

  @override
  String get cartOneCook => 'Your cart holds dishes from one cook at a time';

  @override
  String get cartSwipeHint => 'Swipe to remove';

  @override
  String get cartPromoTitle => 'Promo Code';

  @override
  String get cartPromoHint => 'Enter promo code';

  @override
  String get cartApply => 'Apply';

  @override
  String get cartChange => 'Change';

  @override
  String get cartRemovePromo => 'Remove promo code';

  @override
  String get cartPromoInvalid => 'This code is invalid or no longer available.';

  @override
  String get cartPromoUnavailable =>
      'Promo codes are unavailable right now. Try again at checkout.';

  @override
  String get cartSummary => 'Order Summary';

  @override
  String get cartSubtotal => 'Subtotal';

  @override
  String get cartDelivery => 'Delivery fee';

  @override
  String get cartFree => 'Free';

  @override
  String get cartTotal => 'Total';

  @override
  String get cartContinue => 'Continue to checkout';

  @override
  String get cartEmptyTitle => 'Your cart is empty';

  @override
  String get cartEmptyBody =>
      'Add delicious home-cooked meals from verified local cooks in your neighborhood.';

  @override
  String get cartBrowseCooks => 'Browse cooks';

  @override
  String get cartStorageError =>
      'We could not load or save your cart on this device. Please try again.';

  @override
  String get cartRetry => 'Try again';

  @override
  String get cartStartNewTitle => 'Start a new cart?';

  @override
  String get cartStartNew => 'Start new';

  @override
  String get cartKeepCurrent => 'Keep current';

  @override
  String get checkoutTitle => 'Checkout';

  @override
  String cartPromoApplied(String code, int percent) {
    return '$code applied, -$percent%';
  }

  @override
  String cartDiscount(String code) {
    return 'Discount ($code)';
  }

  @override
  String cartRemoveItem(String name) {
    return 'Remove $name';
  }

  @override
  String cartIncrease(String name) {
    return 'Increase quantity of $name';
  }

  @override
  String cartDecrease(String name) {
    return 'Decrease quantity of $name';
  }

  @override
  String cartQuantity(int quantity) {
    return 'Quantity: $quantity';
  }

  @override
  String cartStartNewBody(String kitchen) {
    return 'Your cart already has dishes from $kitchen. Starting a new cart will replace them with items from the new cook.';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileTooltip => 'Profile';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get profileRoleCustomer => 'Customer';

  @override
  String get profileRoleCook => 'Home cook';

  @override
  String get profileRoleAdmin => 'Admin';

  @override
  String get profileEmailProtected => 'Protected';

  @override
  String get profileEmailNote => 'Email cannot be changed here';

  @override
  String get profileSave => 'Save changes';

  @override
  String get profileSaved => 'Profile updated';

  @override
  String get profileSaveError =>
      'We couldn\'t save your changes. Please try again.';

  @override
  String get mapTitle => 'Cooks near you';

  @override
  String get mapNoCooks => 'No cooks to show on the map right now.';

  @override
  String get mapViewKitchen => 'View kitchen';

  @override
  String get mapYouAreHere => 'You are here';

  @override
  String get mapDefaultLocation =>
      'Showing the area around Cairo. Turn on location to see cooks near you.';

  @override
  String get profilePhotoUploadError =>
      'We couldn\'t upload your photo. Check your connection and try again.';

  @override
  String get profileMyDishes => 'My dishes';

  @override
  String get myDishesTitle => 'My Dishes';

  @override
  String get myDishesTooltip => 'My dishes';

  @override
  String get dishesEmptyTitle => 'No dishes yet';

  @override
  String get dishesEmptyBody =>
      'The dishes you list will appear here so you can keep your menu up to date.';

  @override
  String get dishesLoadError =>
      'We couldn\'t load your dishes. Please try again.';

  @override
  String get dishAvailable => 'Available';

  @override
  String get dishHidden => 'Hidden from customers';

  @override
  String get dishToggleError =>
      'We couldn\'t update this dish. Please try again.';

  @override
  String get editDishTitle => 'Edit dish';

  @override
  String get dishNotFound => 'This dish could not be found.';

  @override
  String get dishNameEn => 'Dish name (English)';

  @override
  String get dishNameAr => 'Dish name (Arabic)';

  @override
  String get dishDescEn => 'Description (English)';

  @override
  String get dishDescAr => 'Description (Arabic)';

  @override
  String get dishPrice => 'Price (EGP)';

  @override
  String get dishServings => 'Servings';

  @override
  String get dishAvailability => 'Available to order';

  @override
  String get dishAvailabilitySub =>
      'Customers can only see and order available dishes.';

  @override
  String get dishNameRequired => 'Enter a dish name in at least one language';

  @override
  String get dishPriceInvalid => 'Enter a price greater than 0';

  @override
  String get dishServingsInvalid => 'Enter a whole number of at least 1';

  @override
  String get dishSave => 'Save dish';

  @override
  String get dishSaved => 'Dish updated';

  @override
  String get dishSaveError => 'We couldn\'t save this dish. Please try again.';

  @override
  String onboardingStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingStep1Title => 'Your kitchen';

  @override
  String get onboardingStep1Sub => 'Tell customers about your home kitchen.';

  @override
  String get kitchenNameLabel => 'Kitchen name';

  @override
  String get kitchenNameHint => 'e.g. Umm Karim\'s Kitchen';

  @override
  String get kitchenBioLabel => 'About your kitchen (optional)';

  @override
  String get kitchenBioHint => 'What do you love to cook?';

  @override
  String get kitchenAddressLabel => 'Kitchen address';

  @override
  String get kitchenAddressHint => 'Street, area, city';

  @override
  String get kitchenAddressNote =>
      'We use this to show you to customers nearby. Only the area is shown, never your door.';

  @override
  String get kitchenNameRequired => 'Enter your kitchen name';

  @override
  String get addressRequired => 'Enter your kitchen address';

  @override
  String get addressNotFound =>
      'We couldn\'t find this address. Check it and try again.';

  @override
  String get addressLookupFailed =>
      'We couldn\'t check the address. Check your connection and try again.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingStep2Title => 'Your ID';

  @override
  String get onboardingStep2Sub =>
      'We check your ID once to keep the community safe. Only you and our review team can see it.';

  @override
  String get idPhotoRequired => 'Add a clear photo of your ID';

  @override
  String get idPhotoPrivate => 'Private: never shown to customers';

  @override
  String get photoTake => 'Take a photo';

  @override
  String get photoChoose => 'Choose from gallery';

  @override
  String get photoRemove => 'Remove photo';

  @override
  String get photoReplace => 'Replace photo';

  @override
  String get photoPickError => 'We couldn\'t open the photo. Please try again.';

  @override
  String get onboardingStep3Title => 'Kitchen & hygiene';

  @override
  String get onboardingStep3Sub => 'Show customers where their food is made.';

  @override
  String get kitchenPhotosLabel => 'Kitchen photos (1 to 5)';

  @override
  String get kitchenPhotoAdd => 'Add photo';

  @override
  String get kitchenPhotosRequired => 'Add at least one kitchen photo';

  @override
  String get kitchenPhotosMax => 'You can add up to 5 photos.';

  @override
  String get hygienePledgeText =>
      'I promise to cook in a clean kitchen, follow food safety rules and use fresh ingredients.';

  @override
  String get hygienePledgeRequired =>
      'Please accept the hygiene pledge to continue';

  @override
  String get submitApplication => 'Submit for review';

  @override
  String get submitApplicationError =>
      'We couldn\'t submit your application. Check your connection and try again.';

  @override
  String get onboardingAlreadySubmitted =>
      'You have already submitted your application.';

  @override
  String get resubmitPhotosNote =>
      'Please add your ID and kitchen photos again before resubmitting.';

  @override
  String get snapSpeakTitle => 'Snap & Speak';

  @override
  String get snapSpeakIntro =>
      'Take a photo of your dish and tell us about it. We will write the listing for you; you check it before it goes live.';

  @override
  String get snapPhotoLabel => 'Dish photo';

  @override
  String get snapPhotoAdd => 'Add a photo';

  @override
  String get voiceLabel => 'Voice note';

  @override
  String get voiceRecord => 'Record a voice note';

  @override
  String get voiceRerecord => 'Record again';

  @override
  String get voiceStop => 'Stop recording';

  @override
  String get voiceRecording => 'Recording... tell us about your dish.';

  @override
  String get voiceRecorded => 'Voice note ready';

  @override
  String get voiceMicDenied =>
      'Microphone access is off. Type a few words about your dish instead, or allow the microphone in your phone settings.';

  @override
  String get voiceOrType => 'Or describe it in words';

  @override
  String get voiceTypeHint => 'e.g. Stuffed vine leaves with rice, feeds 4';

  @override
  String get snapGenerate => 'Create my listing';

  @override
  String get snapGenerating => 'Writing your listing...';

  @override
  String get snapNeedPhoto => 'Add a photo of your dish.';

  @override
  String get snapNeedVoiceOrText => 'Record a voice note or type a few words.';

  @override
  String get snapErrorGenerate =>
      'We could not create the draft. Check your connection and try again.';

  @override
  String get snapErrorDaily =>
      'You have reached today\'s limit of AI listings. Try again tomorrow.';

  @override
  String get snapErrorNotVerified => 'Only verified cooks can add dishes.';

  @override
  String get snapErrorPublish =>
      'We could not publish your dish. Check your connection and try again.';

  @override
  String get draftResumeTitle => 'You have an unfinished listing';

  @override
  String get draftResume => 'Continue';

  @override
  String get draftDiscard => 'Discard';

  @override
  String get reviewTitle => 'Review your listing';

  @override
  String get reviewAiNote =>
      'Drafted by AI from your photo and voice. Check everything, especially the price and allergens, before you publish.';

  @override
  String get reviewPublish => 'Publish dish';

  @override
  String get reviewPublished => 'Your dish is live.';

  @override
  String get reviewNoDraft => 'There is no draft to review.';

  @override
  String get allergensLabel => 'Allergens';

  @override
  String get allergenGluten => 'Gluten';

  @override
  String get allergenDairy => 'Dairy';

  @override
  String get allergenNuts => 'Nuts';

  @override
  String get allergenPeanuts => 'Peanuts';

  @override
  String get allergenEggs => 'Eggs';

  @override
  String get allergenFish => 'Fish';

  @override
  String get allergenShellfish => 'Shellfish';

  @override
  String get allergenSoy => 'Soy';

  @override
  String get allergenSesame => 'Sesame';

  @override
  String get addDish => 'Add dish';

  @override
  String get checkoutDeliveryMethod => 'Delivery Method';

  @override
  String get checkoutFreshKitchen => 'Fresh from kitchen';

  @override
  String get checkoutPickup => 'Pickup';

  @override
  String get checkoutCookDelivers => 'Cook delivers';

  @override
  String get checkoutDeliveryAddress => 'Delivery address';

  @override
  String get cookContactTitle => 'Contact the cook';

  @override
  String get cookContactSub =>
      'Have a note or something to add? Reach the cook now that they accepted your order.';

  @override
  String get cookContactCall => 'Call';

  @override
  String get cookContactWhatsapp => 'WhatsApp';

  @override
  String get cookContactNoPhone => 'The cook has not added a phone number.';

  @override
  String get cookContactError => 'Could not load the contact. Tap to retry.';

  @override
  String get cookContactOpenFailed => 'Could not open the app.';

  @override
  String get checkoutAddShort => 'Add';

  @override
  String get checkoutAddAddress => 'Add delivery address';

  @override
  String get checkoutAddressHint => 'Street, building, neighborhood';

  @override
  String get checkoutAddressDetails =>
      'Floor, apartment, delivery instructions';

  @override
  String get checkoutAddressRequired => 'Please add your delivery address.';

  @override
  String get checkoutAddressInvalid =>
      'Enter a complete street and building address.';

  @override
  String get checkoutSaveAddress => 'Save address';

  @override
  String get checkoutKitchenAddress => 'Kitchen address';

  @override
  String get checkoutPickupNote =>
      'Collect your order directly from the kitchen.';

  @override
  String get checkoutPreparation => 'Preparation & Time';

  @override
  String get checkoutAsap => 'As soon as possible';

  @override
  String checkoutCutoff(String time) {
    return 'Orders close at $time';
  }

  @override
  String get checkoutPaymentMethod => 'Payment Method';

  @override
  String get checkoutCash => 'Cash on delivery';

  @override
  String get checkoutCashPickup => 'Cash at pickup';

  @override
  String get checkoutCashDescription => 'Pay when you receive your order';

  @override
  String get checkoutCard => 'Card';

  @override
  String get checkoutCardDescription => 'Debit or credit card';

  @override
  String get checkoutTestBadge => 'Test';

  @override
  String get checkoutUnavailable =>
      'Checkout is not connected yet. You can review your order and return to your cart.';

  @override
  String get checkoutTotal => 'Total Amount';

  @override
  String get checkoutFeesNote => 'Includes kitchen fees';

  @override
  String get checkoutCookConfirms =>
      'Your cook confirms the order after you place it.';

  @override
  String get checkoutPlaceOrder => 'Place order';

  @override
  String get checkoutContinueCard => 'Continue to card payment';

  @override
  String get checkoutProcessing => 'Placing your order…';

  @override
  String get checkoutSaveFailed =>
      'Your order could not be saved. Your cart is still here. Please try again.';

  @override
  String get checkoutViewCart => 'Back to cart';

  @override
  String get checkoutCancel => 'Cancel';

  @override
  String get checkoutPromo => 'Add a promo code';

  @override
  String get checkoutPaymentTitle => 'Pay by card';

  @override
  String get checkoutSecureTitle => 'Secure card checkout';

  @override
  String get checkoutSecureBody =>
      'Enter your card details below. Paymob securely processes your payment.';

  @override
  String get checkoutPaymentProcessing => 'Processing payment…';

  @override
  String get checkoutPaymentProcessingBody => 'Please keep this screen open.';

  @override
  String get checkoutPaymentFailed => 'Payment declined';

  @override
  String get checkoutPaymentFailedBody =>
      'Nothing was charged. Your cart and checkout details are saved. Try again or choose cash.';

  @override
  String get checkoutReturn => 'Return to checkout';

  @override
  String get checkoutOrderPlaced => 'Order placed!';

  @override
  String get checkoutBrand => 'FRESH & HOMEMADE';

  @override
  String checkoutOrderPending(String kitchen) {
    return '$kitchen will confirm it shortly';
  }

  @override
  String checkoutOrderLabel(String reference) {
    return 'Order #$reference';
  }

  @override
  String get checkoutAwaitingCook => 'Waiting for cook confirmation';

  @override
  String get checkoutViewDetails => 'View order details';

  @override
  String get checkoutBackHome => 'Back to home';

  @override
  String get checkoutMissingOrder => 'We couldn’t find this order.';

  @override
  String get checkoutScheduledFor => 'Requested time';

  @override
  String get checkoutDeliveryFeeNote => 'Pickup is free. Delivery is 15 EGP.';

  @override
  String get checkoutReceiptTitle => 'Order details';

  @override
  String get checkoutEmptyBody =>
      'Add a dish to your cart before checking out.';

  @override
  String get checkoutLoadTestCart => 'Load test cart';

  @override
  String get checkoutSandboxMode => 'Paymob test mode';

  @override
  String get checkoutSandboxBody =>
      'This uses Paymob’s test gateway. No real money is charged.';

  @override
  String get checkoutTestCardLabel => 'Paymob test card';

  @override
  String get checkoutCopyCard => 'Copy test card number';

  @override
  String get checkoutTestCardDetails => 'Expiry: 12/30 · CVV: 123';

  @override
  String get cardNumber => 'Card number';

  @override
  String get cardHolder => 'Name on card';

  @override
  String get cardHolderPlaceholder => 'YOUR NAME';

  @override
  String get cardExpiry => 'Expiry date (MM/YY)';

  @override
  String get cardExpires => 'Expires';

  @override
  String get cardCvv => 'CVV';

  @override
  String get cardNumberInvalid => 'Enter a valid card number.';

  @override
  String get cardHolderRequired => 'Enter the name on your card.';

  @override
  String get cardExpiryInvalid => 'Enter a valid future expiry date.';

  @override
  String get cardCvvInvalid => 'Enter the security code on your card.';

  @override
  String get cardPreparing => 'Preparing your secure payment…';

  @override
  String get cardPrepareFailed =>
      'We couldn’t prepare card payment. Please try again.';

  @override
  String get cardRetryPrepare => 'Prepare card payment';

  @override
  String get cardCheckStatus => 'Check payment status';

  @override
  String get cardConfirmationPending =>
      'Your payment is awaiting confirmation. Check its status before trying another payment.';

  @override
  String get cardSecurityNote =>
      'Your card details are sent directly to Paymob.';

  @override
  String get cardSessionExpired =>
      'This payment session has expired. Prepare a new session to continue.';

  @override
  String get cardBankVerification => 'Bank verification';

  @override
  String get cardBankVerificationHint =>
      'Complete your bank’s verification, then return to check your payment.';

  @override
  String get cardBankLoadFailed =>
      'We couldn’t load bank verification. Return to check your payment status.';

  @override
  String get cardPaymentReview =>
      'Your payment was received, but the order needs review. Please do not pay again.';

  @override
  String get homeBrand => 'Tabkha • طبخة';

  @override
  String get homeSearchTooltip => 'Search';

  @override
  String get homeOffline => 'No connection, showing saved menus';

  @override
  String get homeLocationCurrent => 'Current location';

  @override
  String get homeLocationDefault => 'Cairo (default)';

  @override
  String get homeLocationTooltip => 'Update my location';

  @override
  String get homeNotifications => 'Notifications';

  @override
  String homeCartTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cart, $count items',
      one: 'Cart, 1 item',
      zero: 'Cart, empty',
    );
    return '$_temp0';
  }

  @override
  String homeGreeting(String name) {
    return 'Hello $name';
  }

  @override
  String get homeGreetingNoName => 'Hello';

  @override
  String get homeSubtitle => 'What are you craving today?';

  @override
  String get homeSearchHint => 'Search dishes or cooks';

  @override
  String get homeAllFilters => 'All filters';

  @override
  String get homeFilterDiet => 'Diet';

  @override
  String get homeFilterAllergens => 'Allergens';

  @override
  String get homeFilterPrice => 'Price';

  @override
  String get homeFilterRating => 'Rating';

  @override
  String get homeFilterDistance => 'Distance';

  @override
  String get homeAny => 'Any';

  @override
  String get homeDone => 'Done';

  @override
  String get homeClearFilters => 'Clear filters';

  @override
  String homeAvoidOne(String allergen) {
    return 'No $allergen';
  }

  @override
  String homeAvoidMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avoiding $count',
    );
    return '$_temp0';
  }

  @override
  String get homeAvoidHint => 'Hide dishes that contain:';

  @override
  String homePriceUpTo(String price) {
    return 'Up to $price EGP';
  }

  @override
  String homeRatingAtLeast(String rating) {
    return '$rating★ & up';
  }

  @override
  String homeDistanceWithin(String km) {
    return 'Within $km km';
  }

  @override
  String get homeDietHealthy => 'Healthy';

  @override
  String get homeDietVegetarian => 'Vegetarian';

  @override
  String get homeDietVegan => 'Vegan';

  @override
  String get homeDietSpicy => 'Spicy';

  @override
  String get homeDietLowCarb => 'Low-carb';

  @override
  String get homeAllergenGluten => 'Gluten';

  @override
  String get homeAllergenDairy => 'Dairy';

  @override
  String get homeAllergenNuts => 'Nuts';

  @override
  String get homeAllergenEggs => 'Eggs';

  @override
  String get homeAllergenSeafood => 'Seafood';

  @override
  String get homeAllergenSoy => 'Soy';

  @override
  String get homeAllergenSesame => 'Sesame';

  @override
  String get homeForYou => 'For You';

  @override
  String get homeForYouEmptyTitle => 'No picks yet';

  @override
  String get homeForYouEmptyBody =>
      'Order a few meals and we\'ll suggest dishes you\'ll love.';

  @override
  String homePrice(String price) {
    return '$price EGP';
  }

  @override
  String get homeCooksTitle => 'Verified cooks near you';

  @override
  String get homeCooksSubtitle => 'Nearest first • Kitchen-tested hygiene';

  @override
  String get homeVerified => 'Verified';

  @override
  String get homeNewCook => 'New';

  @override
  String homeRating(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String homeRatingLabel(String rating, int count) {
    return 'Rated $rating from $count reviews';
  }

  @override
  String homeDistanceKm(String km) {
    return '$km km';
  }

  @override
  String homeCapacity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count orders a day',
      one: 'Up to 1 order a day',
    );
    return '$_temp0';
  }

  @override
  String get homeLoading => 'Loading cooks near you';

  @override
  String get homeEmptyTitle => 'No verified cooks nearby';

  @override
  String get homeEmptyBody => 'Try expanding your delivery radius';

  @override
  String get homeEmptyFilteredBody =>
      'No cooks match these filters. Try clearing some.';

  @override
  String get homeWidenDistance => 'Widen distance';

  @override
  String get homeErrorTitle => 'Something went wrong';

  @override
  String get homeErrorBody => 'Unable to load fresh kitchen listings';

  @override
  String get homeRetry => 'Try again';

  @override
  String get cookProfileTitle => 'Cook Profile';

  @override
  String get dishDetailsTitle => 'Dish details';

  @override
  String cookReviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
    );
    return '$_temp0';
  }

  @override
  String cookDistanceAway(String km) {
    return '$km km away';
  }

  @override
  String get cookAcceptingOrders => 'Accepting orders';

  @override
  String get cookClosedToday => 'Closed for today';

  @override
  String get cookCapacityTitle => 'Daily capacity';

  @override
  String get cookCapacityBody => 'Cooked fresh daily in limited portions';

  @override
  String get cookDeadlineTitle => 'Order deadline';

  @override
  String cookDeadlineBody(String time) {
    return 'Order before $time';
  }

  @override
  String get cookClosedBody => 'Closed for today, order tomorrow';

  @override
  String get cookDeliveryTitle => 'Delivery & pickup';

  @override
  String get cookDeliveryBody => 'Choose pickup or delivery at checkout';

  @override
  String get cookSummaryTitle => 'AI review summary';

  @override
  String cookSummaryFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From $count verified orders',
      one: 'From 1 verified order',
    );
    return '$_temp0';
  }

  @override
  String get cookNoSummaryTitle => 'No summary yet';

  @override
  String get cookNoSummaryBody =>
      'We\'ll summarize reviews once a few customers have rated this kitchen.';

  @override
  String get cookTabMenu => 'Menu';

  @override
  String get cookTabReviews => 'Reviews';

  @override
  String get cookTabAbout => 'About';

  @override
  String get cookMenuEmptyTitle => 'No dishes available today';

  @override
  String get cookMenuEmptyBody => 'Check back tomorrow.';

  @override
  String cookAddToCart(String dish) {
    return 'Add $dish to cart';
  }

  @override
  String cookAdded(String dish) {
    return '$dish added to cart';
  }

  @override
  String get cookAddLimit => 'You\'ve reached the limit for this dish';

  @override
  String get cookAddFailed => 'Couldn\'t add this dish. Please try again.';

  @override
  String cookContains(String allergen) {
    return 'Contains $allergen';
  }

  @override
  String get cookReviewsEmptyTitle => 'No reviews yet';

  @override
  String get cookReviewsEmptyBody =>
      'Be the first to order and rate this kitchen.';

  @override
  String get cookReviewsError => 'We couldn\'t load reviews.';

  @override
  String get cookCustomer => 'Customer';

  @override
  String cookStarsLabel(int rating) {
    return 'Rated $rating out of 5';
  }

  @override
  String get cookAboutBio => 'About the kitchen';

  @override
  String get cookAboutAddress => 'Kitchen location';

  @override
  String get cookAboutVerified => 'Kitchen verified by Tabkha';

  @override
  String get cookAboutPledge => 'Took the Tabkha hygiene pledge';

  @override
  String get cookViewCart => 'View cart';

  @override
  String cookViewCartLabel(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View cart, $count items, $total',
      one: 'View cart, 1 item, $total',
    );
    return '$_temp0';
  }

  @override
  String get cookUnavailableTitle => 'Kitchen unavailable';

  @override
  String get cookUnavailableBody =>
      'This kitchen isn\'t taking orders on Tabkha right now.';

  @override
  String get cookBrowseCooks => 'Browse cooks';

  @override
  String get cookErrorBody => 'Unable to load this kitchen';

  @override
  String get cookLoading => 'Loading kitchen';

  @override
  String cookTabWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String dishServingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count servings',
      one: '1 serving',
    );
    return '$_temp0';
  }

  @override
  String dishOpenCook(String kitchen) {
    return 'Open $kitchen';
  }

  @override
  String get dishTags => 'Tags';

  @override
  String get dishAllergenTitle => 'Allergen notice';

  @override
  String get dishAllergenBody =>
      'Always check allergens before ordering. Prepared in a home kitchen.';

  @override
  String get dishNoAllergens => 'The cook listed no allergens.';

  @override
  String dishAddToCart(String total) {
    return 'Add to cart • $total';
  }

  @override
  String get dishSoldOut => 'Sold out for today';

  @override
  String get dishDecrease => 'Decrease quantity';

  @override
  String get dishIncrease => 'Increase quantity';

  @override
  String dishQuantity(int count) {
    return 'Quantity $count';
  }

  @override
  String dishAdded(int count, String dish) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count × $dish added to cart',
      one: '$dish added to cart',
    );
    return '$_temp0';
  }

  @override
  String get dishUnavailableTitle => 'Dish unavailable';

  @override
  String get dishUnavailableBody =>
      'This dish isn\'t available to order right now.';

  @override
  String get dishErrorBody => 'Unable to load this dish';

  @override
  String get dishLoading => 'Loading dish';

  @override
  String get adminBrand => 'Tabkha Admin';

  @override
  String get adminNavApplications => 'Applications';

  @override
  String get adminNavVendors => 'Vendors';

  @override
  String get adminNavPromoCodes => 'Promo codes';

  @override
  String get adminQueueSubtitle =>
      'Review home kitchens and food safety details';

  @override
  String get adminSearchHint => 'Search applicant or kitchen name';

  @override
  String get adminTabPending => 'Pending';

  @override
  String get adminTabApproved => 'Approved';

  @override
  String get adminTabRejected => 'Rejected';

  @override
  String get adminStatusPending => 'Pending review';

  @override
  String get adminStatusVerified => 'Approved';

  @override
  String get adminStatusRejected => 'Rejected';

  @override
  String get adminStatusSuspended => 'Suspended';

  @override
  String adminDishCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes',
      one: '1 dish',
      zero: 'No dishes yet',
    );
    return '$_temp0';
  }

  @override
  String get adminIdUploaded => 'ID uploaded';

  @override
  String get adminIdMissing => 'No ID photo';

  @override
  String get adminUnknownApplicant => 'Unknown applicant';

  @override
  String get adminEmptyPendingTitle => 'No pending applications';

  @override
  String get adminEmptyPendingBody =>
      'All caught up! Every kitchen submission has been reviewed.';

  @override
  String get adminViewApproved => 'View approved kitchens';

  @override
  String get adminEmptyApproved => 'No approved kitchens yet';

  @override
  String get adminEmptyRejected => 'No rejected applications';

  @override
  String adminNoResults(String query) {
    return 'No applications match “$query”';
  }

  @override
  String get adminErrorBody => 'Unable to load applications';

  @override
  String get adminLoading => 'Loading applications';

  @override
  String get adminReviewTitle => 'Application review';

  @override
  String get adminApplicant => 'Applicant details';

  @override
  String get adminKitchenAddress => 'Kitchen address';

  @override
  String get adminIdTitle => 'National ID';

  @override
  String get adminIdPrivate => 'Private document';

  @override
  String get adminIdTapToReveal => 'Tap to reveal the ID photo';

  @override
  String get adminIdHide => 'Hide ID photo';

  @override
  String get adminIdUnavailable => 'ID photo unavailable';

  @override
  String get adminIdUnavailableBody =>
      'It could not be loaded. Ask the cook to upload it again if needed.';

  @override
  String get adminIdNone => 'No ID photo uploaded';

  @override
  String get adminKitchenPhotos => 'Kitchen photos';

  @override
  String get adminNoKitchenPhotos => 'No kitchen photos uploaded';

  @override
  String get adminPledgeTitle => 'Hygiene pledge';

  @override
  String get adminPledgeSigned => 'The cook accepted the hygiene pledge';

  @override
  String get adminPledgeMissing =>
      'The cook has not accepted the hygiene pledge';

  @override
  String get adminReasonLabel => 'Reason (required if rejecting)';

  @override
  String get adminReasonHint =>
      'e.g. The ID photo is blurry. Please upload a clear photo.';

  @override
  String get adminApprove => 'Approve';

  @override
  String get adminReject => 'Reject';

  @override
  String get adminCancel => 'Cancel';

  @override
  String adminApproveConfirmTitle(String kitchen) {
    return 'Approve $kitchen?';
  }

  @override
  String get adminApproveConfirmBody =>
      'The kitchen and its dishes become visible to customers, and the cook is notified.';

  @override
  String adminRejectConfirmTitle(String kitchen) {
    return 'Reject $kitchen?';
  }

  @override
  String get adminRejectConfirmBody =>
      'The cook is notified with your reason and can resubmit.';

  @override
  String adminApproved(String kitchen) {
    return '$kitchen approved';
  }

  @override
  String adminRejected(String kitchen) {
    return '$kitchen rejected';
  }

  @override
  String get adminActionFailed =>
      'Couldn\'t save the decision. Please try again.';

  @override
  String get adminRejectionReason => 'Rejection reason';

  @override
  String get adminNotFoundTitle => 'Application not found';

  @override
  String get adminNotFoundBody => 'It may have been removed.';

  @override
  String get adminBackToQueue => 'Back to applications';

  @override
  String get adminReviewError => 'Unable to load this application';

  @override
  String get adminVendorsTitle => 'Vendors';

  @override
  String get adminVendorsSubtitle => 'Home cooks on Tabkha';

  @override
  String adminActiveCooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active cooks',
      one: '1 active cook',
    );
    return '$_temp0';
  }

  @override
  String get adminVendorsSearchHint => 'Search vendors by name or area';

  @override
  String get adminTabAll => 'All';

  @override
  String get adminTabVerified => 'Verified';

  @override
  String get adminTabSuspended => 'Suspended';

  @override
  String get adminVendorsEmptyAll => 'No vendors yet';

  @override
  String get adminVendorsEmptyVerified => 'No verified kitchens';

  @override
  String get adminVendorsEmptySuspended => 'No suspended kitchens';

  @override
  String adminVendorsNoResults(String query) {
    return 'No vendors match “$query”';
  }

  @override
  String get adminVendorsError => 'Unable to load vendors';

  @override
  String get adminVendorsLoading => 'Loading vendors';

  @override
  String adminCookId(String id) {
    return 'Cook ID: $id';
  }

  @override
  String get adminRating => 'Rating';

  @override
  String get adminCapacity => 'Capacity';

  @override
  String get adminCutoff => 'Order cutoff';

  @override
  String adminShowDetails(String kitchen) {
    return 'Show details for $kitchen';
  }

  @override
  String adminHideDetails(String kitchen) {
    return 'Hide details for $kitchen';
  }

  @override
  String get adminSuspend => 'Suspend kitchen';

  @override
  String get adminReinstate => 'Reinstate kitchen';

  @override
  String adminSuspendConfirmTitle(String kitchen) {
    return 'Suspend $kitchen?';
  }

  @override
  String get adminSuspendConfirmBody =>
      'Her kitchen and dishes are hidden from customers and she is notified. You can reinstate her later.';

  @override
  String adminReinstateConfirmTitle(String kitchen) {
    return 'Reinstate $kitchen?';
  }

  @override
  String get adminReinstateConfirmBody =>
      'Her kitchen and dishes become visible to customers again and she is notified.';

  @override
  String adminSuspended(String kitchen) {
    return '$kitchen suspended';
  }

  @override
  String adminReinstated(String kitchen) {
    return '$kitchen reinstated';
  }

  @override
  String get adminPromoSubtitle => 'Discount vouchers for Tabkha customers';

  @override
  String get adminPromoCreateTooltip => 'Create promo code';

  @override
  String get adminPromoLive => 'Live vouchers';

  @override
  String adminPromoOfTotal(int total) {
    return '/ $total total';
  }

  @override
  String get adminPromoRedeemed => 'Redeemed';

  @override
  String get adminPromoOrders => 'orders';

  @override
  String get adminPromoSearchHint => 'Search by code';

  @override
  String get adminPromoFilterActive => 'Active';

  @override
  String get adminPromoFilterInactive => 'Inactive';

  @override
  String get adminPromoActive => 'Active';

  @override
  String get adminPromoInactive => 'Inactive';

  @override
  String get adminPromoExhausted => 'Exhausted';

  @override
  String adminPromoPercentOff(int percent) {
    return '$percent% off';
  }

  @override
  String adminPromoUsesLeft(int left, int max) {
    return 'Uses left: $left of $max';
  }

  @override
  String adminPromoRedeemedPct(int percent) {
    return '$percent% redeemed';
  }

  @override
  String adminPromoToggleLabel(String code) {
    return '$code active';
  }

  @override
  String adminPromoEdit(String code) {
    return 'Edit $code';
  }

  @override
  String get adminPromoEmptyTitle => 'No promo codes yet';

  @override
  String get adminPromoEmptyBody =>
      'Create your first discount voucher to welcome new customers.';

  @override
  String get adminPromoCreateVoucher => 'Create voucher';

  @override
  String get adminPromoEmptyFilter => 'No codes in this list';

  @override
  String adminPromoNoResults(String query) {
    return 'No codes match “$query”';
  }

  @override
  String get adminPromoError => 'Unable to load promo codes';

  @override
  String get adminPromoLoading => 'Loading promo codes';

  @override
  String get adminPromoCreateTitle => 'Create promo code';

  @override
  String get adminPromoCreateSubtitle => 'Generate a discount voucher';

  @override
  String get adminPromoEditSubtitle => 'The code itself can\'t be changed.';

  @override
  String get adminPromoCodeLabel => 'Promo code';

  @override
  String get adminPromoCodeHint => 'e.g. SUMMER20';

  @override
  String get adminPromoPercentLabel => 'Discount percent';

  @override
  String get adminPromoPercentHint => '1–100';

  @override
  String get adminPromoMaxUsesLabel => 'Maximum uses';

  @override
  String get adminPromoMaxUsesHint => 'e.g. 150';

  @override
  String adminPromoUsedSoFar(int count) {
    return 'Used so far: $count';
  }

  @override
  String get adminPromoCreateButton => 'Create code';

  @override
  String get adminPromoSave => 'Save changes';

  @override
  String get adminPromoErrCodeRequired => 'Enter a code';

  @override
  String get adminPromoErrCodeFormat => 'Use 3–20 letters or digits, no spaces';

  @override
  String get adminPromoErrCodeTaken => 'This code already exists';

  @override
  String get adminPromoErrPercent => 'Enter a whole number from 1 to 100';

  @override
  String get adminPromoErrMaxUses => 'Enter a whole number from 1 to 100,000';

  @override
  String adminPromoErrBelowUsed(int count) {
    return 'Can\'t be less than the $count uses so far';
  }

  @override
  String adminPromoCreated(String code) {
    return '$code created';
  }

  @override
  String adminPromoSaved(String code) {
    return '$code saved';
  }

  @override
  String adminPromoActivated(String code) {
    return '$code activated';
  }

  @override
  String adminPromoDeactivated(String code) {
    return '$code deactivated';
  }

  @override
  String get cookOrdersKitchenLabel => 'TABKHA KITCHEN';

  @override
  String get cookOrdersTitle => 'Orders';

  @override
  String get cookOrdersDishes => 'Dishes';

  @override
  String get cookOrdersVerified => 'Verified kitchen';

  @override
  String get cookOrdersNew => 'New';

  @override
  String get cookOrdersActive => 'Active';

  @override
  String get cookOrdersDone => 'Done';

  @override
  String get cookOrdersNewHint =>
      'A fresh homestyle request! Review the order to accept it or decline.';

  @override
  String get cookOrdersEmptyNew => 'No new orders yet';

  @override
  String get cookOrdersEmptyActive => 'No active orders';

  @override
  String get cookOrdersEmptyDone => 'No finished orders yet';

  @override
  String get cookOrdersEmptyHint =>
      'Orders appear here automatically as your kitchen receives and completes them.';

  @override
  String get cookOrdersLoadError =>
      'Could not load live orders. Check your connection and try again.';

  @override
  String get cookOrdersRetry => 'Retry';

  @override
  String get cookOrdersViewOrders => 'View orders';

  @override
  String get cookOrdersAddDish => 'Add dish';

  @override
  String cookOrdersGreeting(String name) {
    return 'Welcome, $name';
  }

  @override
  String cookOrdersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new orders waiting',
      one: '1 new order waiting',
      zero: 'No new orders waiting',
    );
    return '$_temp0';
  }

  @override
  String cookOrdersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders in progress',
      one: '1 order in progress',
      zero: 'No orders in progress',
    );
    return '$_temp0';
  }

  @override
  String cookOrderNumber(String id) {
    return 'Order #$id';
  }

  @override
  String get cookOrderDetailsTitle => 'Order details';

  @override
  String get cookOrderPlaced => 'Placed';

  @override
  String get cookOrderAccepted => 'Accepted';

  @override
  String get cookOrderPreparing => 'Preparing';

  @override
  String get cookOrderReady => 'Ready';

  @override
  String get cookOrderOutForDelivery => 'Out for delivery';

  @override
  String get cookOrderPickedUp => 'Picked up';

  @override
  String get cookOrderDelivered => 'Delivered';

  @override
  String get cookOrderRated => 'Rated';

  @override
  String get cookOrderRejected => 'Rejected';

  @override
  String get cookOrderCancelled => 'Cancelled';

  @override
  String get cookOrderAccept => 'Accept';

  @override
  String get cookOrderReject => 'Reject';

  @override
  String get cookOrderStartPreparing => 'Start preparing';

  @override
  String get cookOrderMarkReady => 'Mark ready';

  @override
  String get cookOrderDispatch => 'Out for delivery';

  @override
  String get cookOrderPickUp => 'Picked up';

  @override
  String get cookOrderMarkDelivered => 'Mark delivered';

  @override
  String get cookOrderUpdating => 'Updating order…';

  @override
  String get cookOrderNetworkError =>
      'Could not update the order. Check your connection, then try the action again.';

  @override
  String get cookOrderStaleError =>
      'This order has changed. Check its latest status before trying again.';

  @override
  String get cookOrderPermissionError =>
      'A verified kitchen account is required to manage these orders.';

  @override
  String get cookOrderMissing =>
      'This order was not found or is unavailable to your kitchen.';

  @override
  String get cookOrderUpdateError =>
      'Could not update the order. Please try again.';

  @override
  String cookOrderRejectTitle(String id) {
    return 'Reject order #$id?';
  }

  @override
  String get cookOrderRejectBody =>
      'The order will be marked as rejected. You cannot undo this action.';

  @override
  String get cookOrderRejectCardNote =>
      'Rejecting this order does not automatically refund its card payment.';

  @override
  String get cookOrderKeep => 'Keep order';

  @override
  String get cookOrderDelivery => 'Cook delivers';

  @override
  String get cookOrderPickup => 'Customer pickup';

  @override
  String get cookOrderCardPayment => 'Paid online';

  @override
  String get cookOrderCashPayment => 'Cash on handoff';

  @override
  String get cookOrderTotal => 'Order total';

  @override
  String get cookOrderViewDetails => 'View details';

  @override
  String get cookOrderItemsTitle => 'Ordered dishes';

  @override
  String get cookOrderSubtotal => 'Items subtotal';

  @override
  String cookOrderPromo(String code) {
    return 'Promo code: $code';
  }

  @override
  String get cookOrderCommission => 'Platform commission';

  @override
  String get cookOrderTimeline => 'Preparation timeline';

  @override
  String get cookOrderFinished =>
      'This order is finished. No further actions are available.';

  @override
  String get trackingTitle => 'Order tracking';

  @override
  String get trackingTrackOrder => 'Track order';

  @override
  String get trackingUpdates => 'Updates automatically';

  @override
  String get trackingLargeText => 'Large text enabled';

  @override
  String get trackingDetails => 'Order details';

  @override
  String get trackingDelivery => 'Cook delivery';

  @override
  String get trackingPickup => 'Pickup from the kitchen';

  @override
  String get trackingPaidOnline => 'Paid online';

  @override
  String get trackingCash => 'Cash on handoff';

  @override
  String get trackingTotal => 'Total';

  @override
  String get trackingCancelHint =>
      'You can cancel only before the kitchen accepts your order.';

  @override
  String get trackingFindCooks => 'Browse kitchens';

  @override
  String get trackingUnavailable =>
      'This order was not found or is unavailable to your account.';

  @override
  String get trackingLoadError =>
      'Could not load your order. Check your connection and try again.';

  @override
  String get trackingRetry => 'Retry';

  @override
  String get trackingBackHome => 'Back to Home';

  @override
  String get trackingCancelTitle => 'Cancel this order?';

  @override
  String get trackingCancelBody =>
      'We’ll cancel your order if the kitchen hasn’t accepted it yet. This cannot be undone.';

  @override
  String get trackingCardRefundNote =>
      'Cancelling or rejecting an order does not automatically refund its card payment.';

  @override
  String get trackingKeepOrder => 'Keep my order';

  @override
  String get trackingCancel => 'Cancel order';

  @override
  String get trackingCancelling => 'Cancelling…';

  @override
  String get trackingNetworkError =>
      'Could not cancel your order. Check your connection, then try again.';

  @override
  String get trackingStaleError =>
      'Your order has changed. Cancellation is available only before the kitchen accepts it.';

  @override
  String get trackingCancelError =>
      'Could not cancel your order. Please try again.';

  @override
  String get trackingKitchen => 'Your kitchen';

  @override
  String get trackingViewKitchen => 'View kitchen';

  @override
  String get trackingPlacedHint =>
      'Your order is waiting for the kitchen to accept it.';

  @override
  String get trackingAcceptedHint => 'The kitchen has accepted your order.';

  @override
  String get trackingPreparingHint => 'The kitchen is preparing your meal.';

  @override
  String get trackingReadyPickupHint =>
      'Your meal is ready to collect from the kitchen.';

  @override
  String get trackingReadyDeliveryHint =>
      'Your meal is ready and waiting to leave the kitchen.';

  @override
  String get trackingDeliveryHint => 'Your order is on its way to you.';

  @override
  String get trackingPickedUpHint =>
      'Your order has been collected from the kitchen.';

  @override
  String get trackingDeliveredHint =>
      'Your order is complete. Thank you for choosing home cooking.';

  @override
  String get trackingRejectedHint => 'The kitchen could not accept this order.';

  @override
  String get trackingCancelledHint => 'This order has been cancelled.';

  @override
  String get trackingRejectedTitle => 'Order not accepted';

  @override
  String get trackingEnjoyMeal => 'Enjoy your meal!';

  @override
  String trackingDeliveredAt(String time) {
    return 'Delivered at $time';
  }

  @override
  String get trackingNoCashDue => 'No cash payment is due for this order.';

  @override
  String get trackingHistory => 'Order history';

  @override
  String get trackingProgress => 'Order progress';

  @override
  String get trackingCurrentStage => 'Current stage';

  @override
  String get trackingActiveLoadError => 'Could not load your active orders.';

  @override
  String get trackingActiveTitle => 'Your active order';

  @override
  String get mockCheckoutTitle => 'Demo checkout';

  @override
  String get mockCheckoutBody =>
      'Orders are saved on this device only. Cash and card payments are simulated; no money is taken.';

  @override
  String get mockReloadOrders => 'Reload sample orders';

  @override
  String get mockReloadSuccess =>
      'Sample orders reloaded. Your other orders were kept.';

  @override
  String get mockReloadError =>
      'Could not reload sample orders. Please try again.';

  @override
  String get cookOrderAuthError =>
      'The order request could not be authenticated. Sign in again and retry.';

  @override
  String get cookOrderActionPermissionError =>
      'This account cannot update this order. Check that you are signed in as the verified kitchen that owns it.';

  @override
  String get homeDietDessert => 'Desserts';

  @override
  String get homePersonalize => 'Personalize';

  @override
  String get filtersTitle => 'Filters';

  @override
  String filtersActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active',
      one: '1 active',
      zero: 'None active',
    );
    return '$_temp0';
  }

  @override
  String get filtersReset => 'Reset';

  @override
  String get filtersExclude => 'Exclude allergens';

  @override
  String filtersExcluded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count excluded',
      one: '1 excluded',
    );
    return '$_temp0';
  }

  @override
  String get filtersPriceAny => 'Any price';

  @override
  String filtersPriceFrom(String min) {
    return 'From $min EGP';
  }

  @override
  String filtersPriceBetween(String min, String max) {
    return '$min to $max EGP';
  }

  @override
  String filtersPriceMaxEnd(String price) {
    return '$price+ EGP';
  }

  @override
  String get filtersMinRating => 'Minimum rating';

  @override
  String get filtersRatingAny => 'Any rating';

  @override
  String filtersRatingAtLeast(String rating) {
    return '$rating & above';
  }

  @override
  String filtersStarLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars and up',
      one: '1 star and up',
    );
    return '$_temp0';
  }

  @override
  String get filtersMaxDistance => 'Max distance';

  @override
  String filtersShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count results',
      one: 'Show 1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get filtersMyPreferences => 'Dietary preferences';

  @override
  String get searchTitle => 'Search & Filters';

  @override
  String get searchClear => 'Clear search';

  @override
  String get searchTabDishes => 'Dishes';

  @override
  String get searchTabCooks => 'Cooks';

  @override
  String searchFiltersButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filters ($count)',
      zero: 'Filters',
    );
    return '$_temp0';
  }

  @override
  String searchSort(String order) {
    return 'Sort: $order';
  }

  @override
  String get searchSortNearest => 'Nearest';

  @override
  String get searchSortRating => 'Top rated';

  @override
  String get searchSortPrice => 'Lowest price';

  @override
  String get searchMatchesTaste => 'Matches your taste';

  @override
  String get searchEmptyTitle => 'No results';

  @override
  String get searchEmptyBody => 'Try another word or reset the filters.';

  @override
  String get searchError => 'Unable to search right now';

  @override
  String get searchLoading => 'Searching';

  @override
  String searchResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get prefsTitle => 'Dietary Preferences';

  @override
  String get prefsHeaderBadge => 'Custom curation';

  @override
  String get prefsHeaderTitle => 'Personalize your kitchen table';

  @override
  String get prefsHeaderBody =>
      'We use this to personalize your For You picks and filter verified dishes to your lifestyle.';

  @override
  String get prefsPreferTitle => 'I prefer';

  @override
  String get prefsPreferBody =>
      'Select dishes you often crave. These only personalize your picks.';

  @override
  String prefsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
      zero: 'None selected',
    );
    return '$_temp0';
  }

  @override
  String get prefsAvoidTitle => 'Avoid allergens';

  @override
  String get prefsAvoidBody => 'Dishes containing these are hidden.';

  @override
  String prefsFlagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flagged',
      one: '1 flagged',
      zero: 'None',
    );
    return '$_temp0';
  }

  @override
  String get prefsBudgetTitle => 'Budget per meal';

  @override
  String get prefsBudgetBody => 'Shows dishes in this price range.';

  @override
  String get prefsDistanceTitle => 'How far I will travel';

  @override
  String get prefsDistanceBody => 'Cooks further away are hidden by default.';

  @override
  String get prefsSave => 'Save preferences';

  @override
  String get prefsSaved => 'Preferences saved';

  @override
  String get prefsSaveFailed =>
      'Couldn\'t save your preferences. Please try again.';

  @override
  String get prefsLoadError => 'Unable to load your preferences';

  @override
  String get prefsLoading => 'Loading preferences';

  @override
  String get rateTitle => 'Rate Order';

  @override
  String rateOrderNumber(String number) {
    return 'Order #$number';
  }

  @override
  String rateItems(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items ($names)',
      one: '1 item ($names)',
    );
    return '$_temp0';
  }

  @override
  String rateDeliveredAt(String when) {
    return 'Delivered $when';
  }

  @override
  String get rateQuestion => 'How was your meal?';

  @override
  String rateStar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get rateLabel1 => 'Poor';

  @override
  String get rateLabel2 => 'Fair';

  @override
  String get rateLabel3 => 'Good';

  @override
  String get rateLabel4 => 'Very good';

  @override
  String get rateLabel5 => 'Excellent';

  @override
  String rateLabelWithScore(String label, int rating) {
    return '$label ($rating/5)';
  }

  @override
  String get rateTapToRate => 'Tap a star to rate';

  @override
  String get rateLikedMost => 'What did you like most?';

  @override
  String get rateChipTasty => 'Tasty';

  @override
  String get rateChipOnTime => 'On time';

  @override
  String get rateChipGoodPortion => 'Good portion';

  @override
  String get rateChipFresh => 'Fresh';

  @override
  String get rateChipWellPacked => 'Well packed';

  @override
  String get rateCommentLabel => 'Tell others about your meal...';

  @override
  String get rateCommentHint => 'What did you enjoy? Anything to improve?';

  @override
  String get ratePublic => 'Public feedback';

  @override
  String rateHelps(String cook) {
    return 'Your honest feedback helps $cook and your neighbors.';
  }

  @override
  String get rateSubmit => 'Submit review';

  @override
  String get rateSubmitFailed =>
      'Couldn\'t send your review. Please try again.';

  @override
  String get rateThanksTitle => 'Thank you for your review!';

  @override
  String get rateThanksBody =>
      'Your review has been published and helps the Tabkha community grow.';

  @override
  String get rateBackToOrder => 'Back to order';

  @override
  String get rateReviewedTitle => 'You reviewed this order';

  @override
  String get rateNotDeliveredTitle => 'Not ready to rate yet';

  @override
  String get rateNotDeliveredBody =>
      'You can rate this order once it\'s delivered.';

  @override
  String get rateNotYoursTitle => 'Order unavailable';

  @override
  String get rateNotYoursBody => 'You can only rate your own orders.';

  @override
  String get rateLoadError => 'Unable to load this order';

  @override
  String get rateLoading => 'Loading order';

  @override
  String get rateThisOrder => 'Rate this order';

  @override
  String get rateYouRated => 'You rated this order';

  @override
  String get rateView => 'View';

  @override
  String get dishChangePhoto => 'Change photo';

  @override
  String get onboardingLocationTitle => 'Pin your kitchen';

  @override
  String get onboardingLocationSub =>
      'Tap the map to drop a pin on your kitchen. Customers within 10 km will find you.';

  @override
  String get onboardingLocationHint => 'Tap the map to place your pin';

  @override
  String get onboardingLocationUse => 'Use my current location';

  @override
  String get onboardingLocationFinding => 'Finding the address…';

  @override
  String onboardingLocationPinned(String lat, String lng) {
    return 'Pinned location ($lat, $lng)';
  }

  @override
  String get onboardingLocationAddressLabel => 'Your kitchen address';

  @override
  String get onboardingLocationUnavailable =>
      'We couldn\'t get your location. Turn on Location on your phone, or tap the map.';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get darkModeSub => 'Easier on the eyes in low light.';

  @override
  String mapFartherLegend(int km) {
    return 'Grey pins are farther than $km km';
  }
}
