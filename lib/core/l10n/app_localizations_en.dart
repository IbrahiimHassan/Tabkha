// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
  String get adminQueueTitle => 'Application queue';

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
  String get checkoutPreviewTitle => 'Checkout preview';

  @override
  String get checkoutPreviewBody => 'Preview orders are saved on this device.';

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
  String get checkoutPaymentPreview => 'Payment preview';

  @override
  String get checkoutPaymentPreviewBody =>
      'No charge will occur. Paymob checkout will be connected in the next step.';

  @override
  String get checkoutTestCard => 'TEST CARD';

  @override
  String get checkoutCardHolder => 'CARDHOLDER';

  @override
  String get checkoutCardHolderValue => 'TABKHA CUSTOMER';

  @override
  String get checkoutSecureTitle => 'Secure card checkout';

  @override
  String get checkoutSecureBody =>
      'Your card details will be entered in Paymob’s secure checkout.';

  @override
  String get checkoutPreviewPay => 'Preview payment';

  @override
  String get checkoutPreviewDecline => 'Preview a declined payment';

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
  String get checkoutPaymobPending => 'Paymob sandbox is not connected yet.';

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
  String get checkoutLocalOrder =>
      'This is a preview order, saved on your device.';

  @override
  String get checkoutViewDetails => 'View order details';

  @override
  String get checkoutBackHome => 'Back to home';

  @override
  String get checkoutMissingOrder => 'We couldn’t find this order.';

  @override
  String get checkoutScheduledFor => 'Requested time';

  @override
  String get checkoutDeliveryFeeNote =>
      'Pickup is free. The preview delivery fee is 15 EGP.';

  @override
  String get checkoutReceiptTitle => 'Order details';

  @override
  String get checkoutEmptyBody =>
      'Add a dish to your cart before checking out.';

  @override
  String get checkoutPaidPreview => 'Card · preview approved';
}
