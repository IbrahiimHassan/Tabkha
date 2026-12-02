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
}
