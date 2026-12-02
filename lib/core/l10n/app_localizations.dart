import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Tabkha'**
  String get appName;

  /// No description provided for @appNameAr.
  ///
  /// In en, this message translates to:
  /// **'طبخة'**
  String get appNameAr;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'List a dish in 30 seconds.\nEat like someone\'s home.'**
  String get tagline;

  /// No description provided for @largeText.
  ///
  /// In en, this message translates to:
  /// **'Large text'**
  String get largeText;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'User Login'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to order or manage your kitchen'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'name@domain.com'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginButton;

  /// No description provided for @createNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get createNewAccount;

  /// No description provided for @trustBadge.
  ///
  /// In en, this message translates to:
  /// **'Encrypted & Verified Local Marketplace'**
  String get trustBadge;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccountTitle;

  /// No description provided for @createAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join Egypt\'s verified home cook community'**
  String get createAccountSubtitle;

  /// No description provided for @iWantTo.
  ///
  /// In en, this message translates to:
  /// **'I want to...'**
  String get iWantTo;

  /// No description provided for @safeVerified.
  ///
  /// In en, this message translates to:
  /// **'Safe & Verified'**
  String get safeVerified;

  /// No description provided for @roleCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Order food'**
  String get roleCustomerTitle;

  /// No description provided for @roleCustomerSub.
  ///
  /// In en, this message translates to:
  /// **'Find verified home cooks near me'**
  String get roleCustomerSub;

  /// No description provided for @roleCookTitle.
  ///
  /// In en, this message translates to:
  /// **'Sell my cooking'**
  String get roleCookTitle;

  /// No description provided for @roleCookSub.
  ///
  /// In en, this message translates to:
  /// **'Open my home kitchen'**
  String get roleCookSub;

  /// No description provided for @roleCannotChange.
  ///
  /// In en, this message translates to:
  /// **'This choice cannot be changed later.'**
  String get roleCannotChange;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @homeCookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Real Home Cooking'**
  String get homeCookingTitle;

  /// No description provided for @homeCookingSub.
  ///
  /// In en, this message translates to:
  /// **'Crafted with care across Cairo & Giza'**
  String get homeCookingSub;

  /// No description provided for @agreeTerms.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms of Service and Privacy Policy'**
  String get agreeTerms;

  /// No description provided for @createAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountButton;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password'**
  String get forgotTitle;

  /// No description provided for @forgotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send you a link to reset it.'**
  String get forgotSubtitle;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @linkSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Link sent. Check your inbox.'**
  String get linkSentTitle;

  /// No description provided for @linkSentBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a password reset link to {email}. Check your spam folder if you don\'t see it.'**
  String linkSentBody(String email);

  /// No description provided for @needHelp.
  ///
  /// In en, this message translates to:
  /// **'Need help? Reach out to your local Tabkha kitchen host support anytime.'**
  String get needHelp;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to log in'**
  String get backToLogin;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get passwordRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordTooShort;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get nameRequired;

  /// No description provided for @phoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your phone number'**
  String get phoneRequired;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get phoneInvalid;

  /// No description provided for @roleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose how you will use Tabkha'**
  String get roleRequired;

  /// No description provided for @roleNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This role cannot be chosen'**
  String get roleNotAllowed;

  /// No description provided for @confirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get confirmMismatch;

  /// No description provided for @termsRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept the terms to continue'**
  String get termsRequired;

  /// No description provided for @errEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists'**
  String get errEmailInUse;

  /// No description provided for @errInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get errInvalidCredentials;

  /// No description provided for @errTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later'**
  String get errTooManyRequests;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again'**
  String get errNetwork;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again'**
  String get errGeneric;

  /// No description provided for @customerHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get customerHomeTitle;

  /// No description provided for @cookDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Cook dashboard'**
  String get cookDashboardTitle;

  /// No description provided for @underReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your application is under review'**
  String get underReviewTitle;

  /// No description provided for @rejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your application was rejected'**
  String get rejectedTitle;

  /// No description provided for @suspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen is suspended'**
  String get suspendedTitle;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your kitchen'**
  String get onboardingTitle;

  /// No description provided for @adminQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Application queue'**
  String get adminQueueTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @languageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSection;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @appearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSection;

  /// No description provided for @largeTextMode.
  ///
  /// In en, this message translates to:
  /// **'Large text mode'**
  String get largeTextMode;

  /// No description provided for @largeTextSub.
  ///
  /// In en, this message translates to:
  /// **'Makes text bigger and easier to read'**
  String get largeTextSub;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// No description provided for @termsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Terms and Privacy Policy'**
  String get termsPrivacy;

  /// No description provided for @aboutTabkha.
  ///
  /// In en, this message translates to:
  /// **'About Tabkha'**
  String get aboutTabkha;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'Tabkha connects verified home cooks with people who want home-style meals.'**
  String get aboutBody;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get versionLabel;

  /// No description provided for @termsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'The Terms and Privacy Policy will be published before launch.'**
  String get termsComingSoon;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutTitle;

  /// No description provided for @logoutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to log in again to use Tabkha.'**
  String get logoutBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @statusSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get statusSubmitted;

  /// No description provided for @statusInReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get statusInReview;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @underReviewBody.
  ///
  /// In en, this message translates to:
  /// **'We are checking your details. This usually takes one to two days.'**
  String get underReviewBody;

  /// No description provided for @underReviewNote.
  ///
  /// In en, this message translates to:
  /// **'We will notify you as soon as the review is finished.'**
  String get underReviewNote;

  /// No description provided for @rejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Your application needs changes before we can approve it.'**
  String get rejectedBody;

  /// No description provided for @rejectionReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason from the admin'**
  String get rejectionReasonLabel;

  /// No description provided for @noReasonGiven.
  ///
  /// In en, this message translates to:
  /// **'No reason was provided.'**
  String get noReasonGiven;

  /// No description provided for @editResubmit.
  ///
  /// In en, this message translates to:
  /// **'Edit and resubmit'**
  String get editResubmit;

  /// No description provided for @suspendedBody.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen is suspended and cannot receive orders. Your information is read-only.'**
  String get suspendedBody;

  /// No description provided for @suspendedHelp.
  ///
  /// In en, this message translates to:
  /// **'Think this is a mistake? Contact Tabkha support.'**
  String get suspendedHelp;

  /// No description provided for @readOnlyBadge.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get readOnlyBadge;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Cart'**
  String get cartTitle;

  /// No description provided for @cartCurrency.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get cartCurrency;

  /// No description provided for @cartVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get cartVerified;

  /// No description provided for @cartOneCook.
  ///
  /// In en, this message translates to:
  /// **'Your cart holds dishes from one cook at a time'**
  String get cartOneCook;

  /// No description provided for @cartSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe to remove'**
  String get cartSwipeHint;

  /// No description provided for @cartPromoTitle.
  ///
  /// In en, this message translates to:
  /// **'Promo Code'**
  String get cartPromoTitle;

  /// No description provided for @cartPromoHint.
  ///
  /// In en, this message translates to:
  /// **'Enter promo code'**
  String get cartPromoHint;

  /// No description provided for @cartApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get cartApply;

  /// No description provided for @cartChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get cartChange;

  /// No description provided for @cartRemovePromo.
  ///
  /// In en, this message translates to:
  /// **'Remove promo code'**
  String get cartRemovePromo;

  /// No description provided for @cartPromoInvalid.
  ///
  /// In en, this message translates to:
  /// **'This code is invalid or no longer available.'**
  String get cartPromoInvalid;

  /// No description provided for @cartPromoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Promo codes are unavailable right now. Try again at checkout.'**
  String get cartPromoUnavailable;

  /// No description provided for @cartSummary.
  ///
  /// In en, this message translates to:
  /// **'Order Summary'**
  String get cartSummary;

  /// No description provided for @cartSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get cartSubtotal;

  /// No description provided for @cartDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee'**
  String get cartDelivery;

  /// No description provided for @cartFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get cartFree;

  /// No description provided for @cartTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cartTotal;

  /// No description provided for @cartContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to checkout'**
  String get cartContinue;

  /// No description provided for @cartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get cartEmptyTitle;

  /// No description provided for @cartEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add delicious home-cooked meals from verified local cooks in your neighborhood.'**
  String get cartEmptyBody;

  /// No description provided for @cartBrowseCooks.
  ///
  /// In en, this message translates to:
  /// **'Browse cooks'**
  String get cartBrowseCooks;

  /// No description provided for @cartStorageError.
  ///
  /// In en, this message translates to:
  /// **'We could not load or save your cart on this device. Please try again.'**
  String get cartStorageError;

  /// No description provided for @cartRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cartRetry;

  /// No description provided for @cartStartNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new cart?'**
  String get cartStartNewTitle;

  /// No description provided for @cartStartNew.
  ///
  /// In en, this message translates to:
  /// **'Start new'**
  String get cartStartNew;

  /// No description provided for @cartKeepCurrent.
  ///
  /// In en, this message translates to:
  /// **'Keep current'**
  String get cartKeepCurrent;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkoutTitle;

  /// No description provided for @cartPromoApplied.
  ///
  /// In en, this message translates to:
  /// **'{code} applied, -{percent}%'**
  String cartPromoApplied(String code, int percent);

  /// No description provided for @cartDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount ({code})'**
  String cartDiscount(String code);

  /// No description provided for @cartRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String cartRemoveItem(String name);

  /// No description provided for @cartIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity of {name}'**
  String cartIncrease(String name);

  /// No description provided for @cartDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity of {name}'**
  String cartDecrease(String name);

  /// No description provided for @cartQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity: {quantity}'**
  String cartQuantity(int quantity);

  /// No description provided for @cartStartNewBody.
  ///
  /// In en, this message translates to:
  /// **'Your cart already has dishes from {kitchen}. Starting a new cart will replace them with items from the new cook.'**
  String cartStartNewBody(String kitchen);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
