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

  /// No description provided for @notificationView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get notificationView;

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

  /// No description provided for @errNoAccountForEmail.
  ///
  /// In en, this message translates to:
  /// **'There is no account with this email.'**
  String get errNoAccountForEmail;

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
  /// **'Applications'**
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

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTooltip;

  /// No description provided for @editProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfileTitle;

  /// No description provided for @profileRoleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get profileRoleCustomer;

  /// No description provided for @profileRoleCook.
  ///
  /// In en, this message translates to:
  /// **'Home cook'**
  String get profileRoleCook;

  /// No description provided for @profileRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get profileRoleAdmin;

  /// No description provided for @profileEmailProtected.
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get profileEmailProtected;

  /// No description provided for @profileEmailNote.
  ///
  /// In en, this message translates to:
  /// **'Email cannot be changed here'**
  String get profileEmailNote;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get profileSave;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileSaved;

  /// No description provided for @profileSaveError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your changes. Please try again.'**
  String get profileSaveError;

  /// No description provided for @mapTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooks near you'**
  String get mapTitle;

  /// No description provided for @mapNoCooks.
  ///
  /// In en, this message translates to:
  /// **'No cooks to show on the map right now.'**
  String get mapNoCooks;

  /// No description provided for @mapViewKitchen.
  ///
  /// In en, this message translates to:
  /// **'View kitchen'**
  String get mapViewKitchen;

  /// No description provided for @mapYouAreHere.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get mapYouAreHere;

  /// No description provided for @mapDefaultLocation.
  ///
  /// In en, this message translates to:
  /// **'Showing the area around Cairo. Turn on location to see cooks near you.'**
  String get mapDefaultLocation;

  /// No description provided for @profilePhotoUploadError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t upload your photo. Check your connection and try again.'**
  String get profilePhotoUploadError;

  /// No description provided for @profileMyDishes.
  ///
  /// In en, this message translates to:
  /// **'My dishes'**
  String get profileMyDishes;

  /// No description provided for @myDishesTitle.
  ///
  /// In en, this message translates to:
  /// **'My Dishes'**
  String get myDishesTitle;

  /// No description provided for @myDishesTooltip.
  ///
  /// In en, this message translates to:
  /// **'My dishes'**
  String get myDishesTooltip;

  /// No description provided for @dishesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No dishes yet'**
  String get dishesEmptyTitle;

  /// No description provided for @dishesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The dishes you list will appear here so you can keep your menu up to date.'**
  String get dishesEmptyBody;

  /// No description provided for @dishesLoadError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your dishes. Please try again.'**
  String get dishesLoadError;

  /// No description provided for @dishAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get dishAvailable;

  /// No description provided for @dishHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden from customers'**
  String get dishHidden;

  /// No description provided for @dishToggleError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t update this dish. Please try again.'**
  String get dishToggleError;

  /// No description provided for @editDishTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit dish'**
  String get editDishTitle;

  /// No description provided for @dishNotFound.
  ///
  /// In en, this message translates to:
  /// **'This dish could not be found.'**
  String get dishNotFound;

  /// No description provided for @dishNameEn.
  ///
  /// In en, this message translates to:
  /// **'Dish name (English)'**
  String get dishNameEn;

  /// No description provided for @dishNameAr.
  ///
  /// In en, this message translates to:
  /// **'Dish name (Arabic)'**
  String get dishNameAr;

  /// No description provided for @dishDescEn.
  ///
  /// In en, this message translates to:
  /// **'Description (English)'**
  String get dishDescEn;

  /// No description provided for @dishDescAr.
  ///
  /// In en, this message translates to:
  /// **'Description (Arabic)'**
  String get dishDescAr;

  /// No description provided for @dishPrice.
  ///
  /// In en, this message translates to:
  /// **'Price (EGP)'**
  String get dishPrice;

  /// No description provided for @dishServings.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get dishServings;

  /// No description provided for @dishAvailability.
  ///
  /// In en, this message translates to:
  /// **'Available to order'**
  String get dishAvailability;

  /// No description provided for @dishAvailabilitySub.
  ///
  /// In en, this message translates to:
  /// **'Customers can only see and order available dishes.'**
  String get dishAvailabilitySub;

  /// No description provided for @dishNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a dish name in at least one language'**
  String get dishNameRequired;

  /// No description provided for @dishPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a price greater than 0'**
  String get dishPriceInvalid;

  /// No description provided for @dishServingsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of at least 1'**
  String get dishServingsInvalid;

  /// No description provided for @dishSave.
  ///
  /// In en, this message translates to:
  /// **'Save dish'**
  String get dishSave;

  /// No description provided for @dishSaved.
  ///
  /// In en, this message translates to:
  /// **'Dish updated'**
  String get dishSaved;

  /// No description provided for @dishSaveError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save this dish. Please try again.'**
  String get dishSaveError;

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepOf(int current, int total);

  /// No description provided for @onboardingStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen'**
  String get onboardingStep1Title;

  /// No description provided for @onboardingStep1Sub.
  ///
  /// In en, this message translates to:
  /// **'Tell customers about your home kitchen.'**
  String get onboardingStep1Sub;

  /// No description provided for @kitchenNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Kitchen name'**
  String get kitchenNameLabel;

  /// No description provided for @kitchenNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Umm Karim\'s Kitchen'**
  String get kitchenNameHint;

  /// No description provided for @kitchenBioLabel.
  ///
  /// In en, this message translates to:
  /// **'About your kitchen (optional)'**
  String get kitchenBioLabel;

  /// No description provided for @kitchenBioHint.
  ///
  /// In en, this message translates to:
  /// **'What do you love to cook?'**
  String get kitchenBioHint;

  /// No description provided for @kitchenAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Kitchen address'**
  String get kitchenAddressLabel;

  /// No description provided for @kitchenAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Street, area, city'**
  String get kitchenAddressHint;

  /// No description provided for @kitchenAddressNote.
  ///
  /// In en, this message translates to:
  /// **'We use this to show you to customers nearby. Only the area is shown, never your door.'**
  String get kitchenAddressNote;

  /// No description provided for @kitchenNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your kitchen name'**
  String get kitchenNameRequired;

  /// No description provided for @addressRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your kitchen address'**
  String get addressRequired;

  /// No description provided for @addressNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this address. Check it and try again.'**
  String get addressNotFound;

  /// No description provided for @addressLookupFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check the address. Check your connection and try again.'**
  String get addressLookupFailed;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Your ID'**
  String get onboardingStep2Title;

  /// No description provided for @onboardingStep2Sub.
  ///
  /// In en, this message translates to:
  /// **'We check your ID once to keep the community safe. Only you and our review team can see it.'**
  String get onboardingStep2Sub;

  /// No description provided for @idPhotoRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a clear photo of your ID'**
  String get idPhotoRequired;

  /// No description provided for @idPhotoPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private: never shown to customers'**
  String get idPhotoPrivate;

  /// No description provided for @photoTake.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoTake;

  /// No description provided for @photoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoChoose;

  /// No description provided for @photoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get photoRemove;

  /// No description provided for @photoReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace photo'**
  String get photoReplace;

  /// No description provided for @photoPickError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open the photo. Please try again.'**
  String get photoPickError;

  /// No description provided for @onboardingStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Kitchen & hygiene'**
  String get onboardingStep3Title;

  /// No description provided for @onboardingStep3Sub.
  ///
  /// In en, this message translates to:
  /// **'Show customers where their food is made.'**
  String get onboardingStep3Sub;

  /// No description provided for @kitchenPhotosLabel.
  ///
  /// In en, this message translates to:
  /// **'Kitchen photos (1 to 5)'**
  String get kitchenPhotosLabel;

  /// No description provided for @kitchenPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get kitchenPhotoAdd;

  /// No description provided for @kitchenPhotosRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one kitchen photo'**
  String get kitchenPhotosRequired;

  /// No description provided for @kitchenPhotosMax.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 5 photos.'**
  String get kitchenPhotosMax;

  /// No description provided for @hygienePledgeText.
  ///
  /// In en, this message translates to:
  /// **'I promise to cook in a clean kitchen, follow food safety rules and use fresh ingredients.'**
  String get hygienePledgeText;

  /// No description provided for @hygienePledgeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept the hygiene pledge to continue'**
  String get hygienePledgeRequired;

  /// No description provided for @submitApplication.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submitApplication;

  /// No description provided for @submitApplicationError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t submit your application. Check your connection and try again.'**
  String get submitApplicationError;

  /// No description provided for @onboardingAlreadySubmitted.
  ///
  /// In en, this message translates to:
  /// **'You have already submitted your application.'**
  String get onboardingAlreadySubmitted;

  /// No description provided for @resubmitPhotosNote.
  ///
  /// In en, this message translates to:
  /// **'Please add your ID and kitchen photos again before resubmitting.'**
  String get resubmitPhotosNote;

  /// No description provided for @snapSpeakTitle.
  ///
  /// In en, this message translates to:
  /// **'Snap & Speak'**
  String get snapSpeakTitle;

  /// No description provided for @snapSpeakIntro.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of your dish and tell us about it. We will write the listing for you; you check it before it goes live.'**
  String get snapSpeakIntro;

  /// No description provided for @snapPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Dish photo'**
  String get snapPhotoLabel;

  /// No description provided for @snapPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get snapPhotoAdd;

  /// No description provided for @voiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceLabel;

  /// No description provided for @voiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a voice note'**
  String get voiceRecord;

  /// No description provided for @voiceRerecord.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get voiceRerecord;

  /// No description provided for @voiceStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get voiceStop;

  /// No description provided for @voiceRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording... tell us about your dish.'**
  String get voiceRecording;

  /// No description provided for @voiceRecorded.
  ///
  /// In en, this message translates to:
  /// **'Voice note ready'**
  String get voiceRecorded;

  /// No description provided for @voiceMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off. Type a few words about your dish instead, or allow the microphone in your phone settings.'**
  String get voiceMicDenied;

  /// No description provided for @voiceOrType.
  ///
  /// In en, this message translates to:
  /// **'Or describe it in words'**
  String get voiceOrType;

  /// No description provided for @voiceTypeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Stuffed vine leaves with rice, feeds 4'**
  String get voiceTypeHint;

  /// No description provided for @snapGenerate.
  ///
  /// In en, this message translates to:
  /// **'Create my listing'**
  String get snapGenerate;

  /// No description provided for @snapGenerating.
  ///
  /// In en, this message translates to:
  /// **'Writing your listing...'**
  String get snapGenerating;

  /// No description provided for @snapNeedPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo of your dish.'**
  String get snapNeedPhoto;

  /// No description provided for @snapNeedVoiceOrText.
  ///
  /// In en, this message translates to:
  /// **'Record a voice note or type a few words.'**
  String get snapNeedVoiceOrText;

  /// No description provided for @snapErrorGenerate.
  ///
  /// In en, this message translates to:
  /// **'We could not create the draft. Check your connection and try again.'**
  String get snapErrorGenerate;

  /// No description provided for @snapErrorDaily.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s limit of AI listings. Try again tomorrow.'**
  String get snapErrorDaily;

  /// No description provided for @snapErrorNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Only verified cooks can add dishes.'**
  String get snapErrorNotVerified;

  /// No description provided for @snapErrorPublish.
  ///
  /// In en, this message translates to:
  /// **'We could not publish your dish. Check your connection and try again.'**
  String get snapErrorPublish;

  /// No description provided for @draftResumeTitle.
  ///
  /// In en, this message translates to:
  /// **'You have an unfinished listing'**
  String get draftResumeTitle;

  /// No description provided for @draftResume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get draftResume;

  /// No description provided for @draftDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get draftDiscard;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your listing'**
  String get reviewTitle;

  /// No description provided for @reviewAiNote.
  ///
  /// In en, this message translates to:
  /// **'Drafted by AI from your photo and voice. Check everything, especially the price and allergens, before you publish.'**
  String get reviewAiNote;

  /// No description provided for @reviewPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish dish'**
  String get reviewPublish;

  /// No description provided for @reviewPublished.
  ///
  /// In en, this message translates to:
  /// **'Your dish is live.'**
  String get reviewPublished;

  /// No description provided for @reviewNoDraft.
  ///
  /// In en, this message translates to:
  /// **'There is no draft to review.'**
  String get reviewNoDraft;

  /// No description provided for @allergensLabel.
  ///
  /// In en, this message translates to:
  /// **'Allergens'**
  String get allergensLabel;

  /// No description provided for @allergenGluten.
  ///
  /// In en, this message translates to:
  /// **'Gluten'**
  String get allergenGluten;

  /// No description provided for @allergenDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get allergenDairy;

  /// No description provided for @allergenNuts.
  ///
  /// In en, this message translates to:
  /// **'Nuts'**
  String get allergenNuts;

  /// No description provided for @allergenPeanuts.
  ///
  /// In en, this message translates to:
  /// **'Peanuts'**
  String get allergenPeanuts;

  /// No description provided for @allergenEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get allergenEggs;

  /// No description provided for @allergenFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get allergenFish;

  /// No description provided for @allergenShellfish.
  ///
  /// In en, this message translates to:
  /// **'Shellfish'**
  String get allergenShellfish;

  /// No description provided for @allergenSoy.
  ///
  /// In en, this message translates to:
  /// **'Soy'**
  String get allergenSoy;

  /// No description provided for @allergenSesame.
  ///
  /// In en, this message translates to:
  /// **'Sesame'**
  String get allergenSesame;

  /// No description provided for @addDish.
  ///
  /// In en, this message translates to:
  /// **'Add dish'**
  String get addDish;

  /// No description provided for @checkoutDeliveryMethod.
  ///
  /// In en, this message translates to:
  /// **'Delivery Method'**
  String get checkoutDeliveryMethod;

  /// No description provided for @checkoutFreshKitchen.
  ///
  /// In en, this message translates to:
  /// **'Fresh from kitchen'**
  String get checkoutFreshKitchen;

  /// No description provided for @checkoutPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get checkoutPickup;

  /// No description provided for @checkoutCookDelivers.
  ///
  /// In en, this message translates to:
  /// **'Cook delivers'**
  String get checkoutCookDelivers;

  /// No description provided for @checkoutDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get checkoutDeliveryAddress;

  /// No description provided for @cookContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact the cook'**
  String get cookContactTitle;

  /// No description provided for @cookContactSub.
  ///
  /// In en, this message translates to:
  /// **'Have a note or something to add? Reach the cook now that they accepted your order.'**
  String get cookContactSub;

  /// No description provided for @cookContactCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get cookContactCall;

  /// No description provided for @cookContactWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get cookContactWhatsapp;

  /// No description provided for @cookContactNoPhone.
  ///
  /// In en, this message translates to:
  /// **'The cook has not added a phone number.'**
  String get cookContactNoPhone;

  /// No description provided for @cookContactError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the contact. Tap to retry.'**
  String get cookContactError;

  /// No description provided for @cookContactOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the app.'**
  String get cookContactOpenFailed;

  /// No description provided for @checkoutAddShort.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get checkoutAddShort;

  /// No description provided for @checkoutAddAddress.
  ///
  /// In en, this message translates to:
  /// **'Add delivery address'**
  String get checkoutAddAddress;

  /// No description provided for @checkoutAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Street, building, neighborhood'**
  String get checkoutAddressHint;

  /// No description provided for @checkoutAddressDetails.
  ///
  /// In en, this message translates to:
  /// **'Floor, apartment, delivery instructions'**
  String get checkoutAddressDetails;

  /// No description provided for @checkoutAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Please add your delivery address.'**
  String get checkoutAddressRequired;

  /// No description provided for @checkoutAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a complete street and building address.'**
  String get checkoutAddressInvalid;

  /// No description provided for @checkoutSaveAddress.
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get checkoutSaveAddress;

  /// No description provided for @checkoutKitchenAddress.
  ///
  /// In en, this message translates to:
  /// **'Kitchen address'**
  String get checkoutKitchenAddress;

  /// No description provided for @checkoutPickupNote.
  ///
  /// In en, this message translates to:
  /// **'Collect your order directly from the kitchen.'**
  String get checkoutPickupNote;

  /// No description provided for @checkoutPreparation.
  ///
  /// In en, this message translates to:
  /// **'Preparation & Time'**
  String get checkoutPreparation;

  /// No description provided for @checkoutAsap.
  ///
  /// In en, this message translates to:
  /// **'As soon as possible'**
  String get checkoutAsap;

  /// No description provided for @checkoutCutoff.
  ///
  /// In en, this message translates to:
  /// **'Orders close at {time}'**
  String checkoutCutoff(String time);

  /// No description provided for @checkoutPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get checkoutPaymentMethod;

  /// No description provided for @checkoutCash.
  ///
  /// In en, this message translates to:
  /// **'Cash on delivery'**
  String get checkoutCash;

  /// No description provided for @checkoutCashPickup.
  ///
  /// In en, this message translates to:
  /// **'Cash at pickup'**
  String get checkoutCashPickup;

  /// No description provided for @checkoutCashDescription.
  ///
  /// In en, this message translates to:
  /// **'Pay when you receive your order'**
  String get checkoutCashDescription;

  /// No description provided for @checkoutCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get checkoutCard;

  /// No description provided for @checkoutCardDescription.
  ///
  /// In en, this message translates to:
  /// **'Debit or credit card'**
  String get checkoutCardDescription;

  /// No description provided for @checkoutTestBadge.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get checkoutTestBadge;

  /// No description provided for @checkoutUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Checkout is not connected yet. You can review your order and return to your cart.'**
  String get checkoutUnavailable;

  /// No description provided for @checkoutTotal.
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get checkoutTotal;

  /// No description provided for @checkoutFeesNote.
  ///
  /// In en, this message translates to:
  /// **'Includes kitchen fees'**
  String get checkoutFeesNote;

  /// No description provided for @checkoutCookConfirms.
  ///
  /// In en, this message translates to:
  /// **'Your cook confirms the order after you place it.'**
  String get checkoutCookConfirms;

  /// No description provided for @checkoutPlaceOrder.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get checkoutPlaceOrder;

  /// No description provided for @checkoutContinueCard.
  ///
  /// In en, this message translates to:
  /// **'Continue to card payment'**
  String get checkoutContinueCard;

  /// No description provided for @checkoutProcessing.
  ///
  /// In en, this message translates to:
  /// **'Placing your order…'**
  String get checkoutProcessing;

  /// No description provided for @checkoutSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your order could not be saved. Your cart is still here. Please try again.'**
  String get checkoutSaveFailed;

  /// No description provided for @checkoutViewCart.
  ///
  /// In en, this message translates to:
  /// **'Back to cart'**
  String get checkoutViewCart;

  /// No description provided for @checkoutCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get checkoutCancel;

  /// No description provided for @checkoutPromo.
  ///
  /// In en, this message translates to:
  /// **'Add a promo code'**
  String get checkoutPromo;

  /// No description provided for @checkoutPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay by card'**
  String get checkoutPaymentTitle;

  /// No description provided for @checkoutSecureTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure card checkout'**
  String get checkoutSecureTitle;

  /// No description provided for @checkoutSecureBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your card details below. Paymob securely processes your payment.'**
  String get checkoutSecureBody;

  /// No description provided for @checkoutPaymentProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing payment…'**
  String get checkoutPaymentProcessing;

  /// No description provided for @checkoutPaymentProcessingBody.
  ///
  /// In en, this message translates to:
  /// **'Please keep this screen open.'**
  String get checkoutPaymentProcessingBody;

  /// No description provided for @checkoutPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment declined'**
  String get checkoutPaymentFailed;

  /// No description provided for @checkoutPaymentFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was charged. Your cart and checkout details are saved. Try again or choose cash.'**
  String get checkoutPaymentFailedBody;

  /// No description provided for @checkoutReturn.
  ///
  /// In en, this message translates to:
  /// **'Return to checkout'**
  String get checkoutReturn;

  /// No description provided for @checkoutOrderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order placed!'**
  String get checkoutOrderPlaced;

  /// No description provided for @checkoutBrand.
  ///
  /// In en, this message translates to:
  /// **'FRESH & HOMEMADE'**
  String get checkoutBrand;

  /// No description provided for @checkoutOrderPending.
  ///
  /// In en, this message translates to:
  /// **'{kitchen} will confirm it shortly'**
  String checkoutOrderPending(String kitchen);

  /// No description provided for @checkoutOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Order #{reference}'**
  String checkoutOrderLabel(String reference);

  /// No description provided for @checkoutAwaitingCook.
  ///
  /// In en, this message translates to:
  /// **'Waiting for cook confirmation'**
  String get checkoutAwaitingCook;

  /// No description provided for @checkoutViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View order details'**
  String get checkoutViewDetails;

  /// No description provided for @checkoutBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get checkoutBackHome;

  /// No description provided for @checkoutMissingOrder.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t find this order.'**
  String get checkoutMissingOrder;

  /// No description provided for @checkoutScheduledFor.
  ///
  /// In en, this message translates to:
  /// **'Requested time'**
  String get checkoutScheduledFor;

  /// No description provided for @checkoutDeliveryFeeNote.
  ///
  /// In en, this message translates to:
  /// **'Pickup is free. Delivery is 15 EGP.'**
  String get checkoutDeliveryFeeNote;

  /// No description provided for @checkoutReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get checkoutReceiptTitle;

  /// No description provided for @checkoutEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a dish to your cart before checking out.'**
  String get checkoutEmptyBody;

  /// No description provided for @checkoutLoadTestCart.
  ///
  /// In en, this message translates to:
  /// **'Load test cart'**
  String get checkoutLoadTestCart;

  /// No description provided for @checkoutSandboxMode.
  ///
  /// In en, this message translates to:
  /// **'Paymob test mode'**
  String get checkoutSandboxMode;

  /// No description provided for @checkoutSandboxBody.
  ///
  /// In en, this message translates to:
  /// **'This uses Paymob’s test gateway. No real money is charged.'**
  String get checkoutSandboxBody;

  /// No description provided for @checkoutTestCardLabel.
  ///
  /// In en, this message translates to:
  /// **'Paymob test card'**
  String get checkoutTestCardLabel;

  /// No description provided for @checkoutCopyCard.
  ///
  /// In en, this message translates to:
  /// **'Copy test card number'**
  String get checkoutCopyCard;

  /// No description provided for @checkoutTestCardDetails.
  ///
  /// In en, this message translates to:
  /// **'Expiry: 12/30 · CVV: 123'**
  String get checkoutTestCardDetails;

  /// No description provided for @cardNumber.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get cardNumber;

  /// No description provided for @cardHolder.
  ///
  /// In en, this message translates to:
  /// **'Name on card'**
  String get cardHolder;

  /// No description provided for @cardHolderPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'YOUR NAME'**
  String get cardHolderPlaceholder;

  /// No description provided for @cardExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry date (MM/YY)'**
  String get cardExpiry;

  /// No description provided for @cardExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get cardExpires;

  /// No description provided for @cardCvv.
  ///
  /// In en, this message translates to:
  /// **'CVV'**
  String get cardCvv;

  /// No description provided for @cardNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid card number.'**
  String get cardNumberInvalid;

  /// No description provided for @cardHolderRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the name on your card.'**
  String get cardHolderRequired;

  /// No description provided for @cardExpiryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid future expiry date.'**
  String get cardExpiryInvalid;

  /// No description provided for @cardCvvInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the security code on your card.'**
  String get cardCvvInvalid;

  /// No description provided for @cardPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing your secure payment…'**
  String get cardPreparing;

  /// No description provided for @cardPrepareFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t prepare card payment. Please try again.'**
  String get cardPrepareFailed;

  /// No description provided for @cardRetryPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare card payment'**
  String get cardRetryPrepare;

  /// No description provided for @cardCheckStatus.
  ///
  /// In en, this message translates to:
  /// **'Check payment status'**
  String get cardCheckStatus;

  /// No description provided for @cardConfirmationPending.
  ///
  /// In en, this message translates to:
  /// **'Your payment is awaiting confirmation. Check its status before trying another payment.'**
  String get cardConfirmationPending;

  /// No description provided for @cardSecurityNote.
  ///
  /// In en, this message translates to:
  /// **'Your card details are sent directly to Paymob.'**
  String get cardSecurityNote;

  /// No description provided for @cardSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'This payment session has expired. Prepare a new session to continue.'**
  String get cardSessionExpired;

  /// No description provided for @cardBankVerification.
  ///
  /// In en, this message translates to:
  /// **'Bank verification'**
  String get cardBankVerification;

  /// No description provided for @cardBankVerificationHint.
  ///
  /// In en, this message translates to:
  /// **'Complete your bank’s verification, then return to check your payment.'**
  String get cardBankVerificationHint;

  /// No description provided for @cardBankLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load bank verification. Return to check your payment status.'**
  String get cardBankLoadFailed;

  /// No description provided for @cardPaymentReview.
  ///
  /// In en, this message translates to:
  /// **'Your payment was received, but the order needs review. Please do not pay again.'**
  String get cardPaymentReview;

  /// No description provided for @homeBrand.
  ///
  /// In en, this message translates to:
  /// **'Tabkha • طبخة'**
  String get homeBrand;

  /// No description provided for @homeSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get homeSearchTooltip;

  /// No description provided for @homeOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection, showing saved menus'**
  String get homeOffline;

  /// No description provided for @homeLocationCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get homeLocationCurrent;

  /// No description provided for @homeLocationDefault.
  ///
  /// In en, this message translates to:
  /// **'Cairo (default)'**
  String get homeLocationDefault;

  /// No description provided for @homeLocationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Update my location'**
  String get homeLocationTooltip;

  /// No description provided for @homeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get homeNotifications;

  /// No description provided for @homeCartTooltip.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Cart, empty} =1{Cart, 1 item} other{Cart, {count} items}}'**
  String homeCartTooltip(int count);

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeGreetingNoName.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeGreetingNoName;

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What are you craving today?'**
  String get homeSubtitle;

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search dishes or cooks'**
  String get homeSearchHint;

  /// No description provided for @homeAllFilters.
  ///
  /// In en, this message translates to:
  /// **'All filters'**
  String get homeAllFilters;

  /// No description provided for @homeFilterDiet.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get homeFilterDiet;

  /// No description provided for @homeFilterAllergens.
  ///
  /// In en, this message translates to:
  /// **'Allergens'**
  String get homeFilterAllergens;

  /// No description provided for @homeFilterPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get homeFilterPrice;

  /// No description provided for @homeFilterRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get homeFilterRating;

  /// No description provided for @homeFilterDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get homeFilterDistance;

  /// No description provided for @homeAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get homeAny;

  /// No description provided for @homeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get homeDone;

  /// No description provided for @homeClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get homeClearFilters;

  /// No description provided for @homeAvoidOne.
  ///
  /// In en, this message translates to:
  /// **'No {allergen}'**
  String homeAvoidOne(String allergen);

  /// No description provided for @homeAvoidMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Avoiding {count}}}'**
  String homeAvoidMany(int count);

  /// No description provided for @homeAvoidHint.
  ///
  /// In en, this message translates to:
  /// **'Hide dishes that contain:'**
  String get homeAvoidHint;

  /// No description provided for @homePriceUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {price} EGP'**
  String homePriceUpTo(String price);

  /// No description provided for @homeRatingAtLeast.
  ///
  /// In en, this message translates to:
  /// **'{rating}★ & up'**
  String homeRatingAtLeast(String rating);

  /// No description provided for @homeDistanceWithin.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String homeDistanceWithin(String km);

  /// No description provided for @homeDietHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get homeDietHealthy;

  /// No description provided for @homeDietVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get homeDietVegetarian;

  /// No description provided for @homeDietVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get homeDietVegan;

  /// No description provided for @homeDietSpicy.
  ///
  /// In en, this message translates to:
  /// **'Spicy'**
  String get homeDietSpicy;

  /// No description provided for @homeDietLowCarb.
  ///
  /// In en, this message translates to:
  /// **'Low-carb'**
  String get homeDietLowCarb;

  /// No description provided for @homeAllergenGluten.
  ///
  /// In en, this message translates to:
  /// **'Gluten'**
  String get homeAllergenGluten;

  /// No description provided for @homeAllergenDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get homeAllergenDairy;

  /// No description provided for @homeAllergenNuts.
  ///
  /// In en, this message translates to:
  /// **'Nuts'**
  String get homeAllergenNuts;

  /// No description provided for @homeAllergenEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get homeAllergenEggs;

  /// No description provided for @homeAllergenSeafood.
  ///
  /// In en, this message translates to:
  /// **'Seafood'**
  String get homeAllergenSeafood;

  /// No description provided for @homeAllergenSoy.
  ///
  /// In en, this message translates to:
  /// **'Soy'**
  String get homeAllergenSoy;

  /// No description provided for @homeAllergenSesame.
  ///
  /// In en, this message translates to:
  /// **'Sesame'**
  String get homeAllergenSesame;

  /// No description provided for @homeForYou.
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get homeForYou;

  /// No description provided for @homeForYouEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No picks yet'**
  String get homeForYouEmptyTitle;

  /// No description provided for @homeForYouEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Order a few meals and we\'ll suggest dishes you\'ll love.'**
  String get homeForYouEmptyBody;

  /// No description provided for @homePrice.
  ///
  /// In en, this message translates to:
  /// **'{price} EGP'**
  String homePrice(String price);

  /// No description provided for @homeCooksTitle.
  ///
  /// In en, this message translates to:
  /// **'Verified cooks near you'**
  String get homeCooksTitle;

  /// No description provided for @homeCooksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Nearest first • Kitchen-tested hygiene'**
  String get homeCooksSubtitle;

  /// No description provided for @homeVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get homeVerified;

  /// No description provided for @homeNewCook.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get homeNewCook;

  /// No description provided for @homeRating.
  ///
  /// In en, this message translates to:
  /// **'{rating} ({count})'**
  String homeRating(String rating, int count);

  /// No description provided for @homeRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} from {count} reviews'**
  String homeRatingLabel(String rating, int count);

  /// No description provided for @homeDistanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String homeDistanceKm(String km);

  /// No description provided for @homeCapacity.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Up to 1 order a day} other{Up to {count} orders a day}}'**
  String homeCapacity(int count);

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading cooks near you'**
  String get homeLoading;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No verified cooks nearby'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try expanding your delivery radius'**
  String get homeEmptyBody;

  /// No description provided for @homeEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'No cooks match these filters. Try clearing some.'**
  String get homeEmptyFilteredBody;

  /// No description provided for @homeWidenDistance.
  ///
  /// In en, this message translates to:
  /// **'Widen distance'**
  String get homeWidenDistance;

  /// No description provided for @homeErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get homeErrorTitle;

  /// No description provided for @homeErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Unable to load fresh kitchen listings'**
  String get homeErrorBody;

  /// No description provided for @homeRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get homeRetry;

  /// No description provided for @cookProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Cook Profile'**
  String get cookProfileTitle;

  /// No description provided for @dishDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Dish details'**
  String get dishDetailsTitle;

  /// No description provided for @cookReviewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String cookReviewsCount(int count);

  /// No description provided for @cookDistanceAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String cookDistanceAway(String km);

  /// No description provided for @cookAcceptingOrders.
  ///
  /// In en, this message translates to:
  /// **'Accepting orders'**
  String get cookAcceptingOrders;

  /// No description provided for @cookClosedToday.
  ///
  /// In en, this message translates to:
  /// **'Closed for today'**
  String get cookClosedToday;

  /// No description provided for @cookCapacityTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily capacity'**
  String get cookCapacityTitle;

  /// No description provided for @cookCapacityBody.
  ///
  /// In en, this message translates to:
  /// **'Cooked fresh daily in limited portions'**
  String get cookCapacityBody;

  /// No description provided for @cookDeadlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Order deadline'**
  String get cookDeadlineTitle;

  /// No description provided for @cookDeadlineBody.
  ///
  /// In en, this message translates to:
  /// **'Order before {time}'**
  String cookDeadlineBody(String time);

  /// No description provided for @cookClosedBody.
  ///
  /// In en, this message translates to:
  /// **'Closed for today, order tomorrow'**
  String get cookClosedBody;

  /// No description provided for @cookDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery & pickup'**
  String get cookDeliveryTitle;

  /// No description provided for @cookDeliveryBody.
  ///
  /// In en, this message translates to:
  /// **'Choose pickup or delivery at checkout'**
  String get cookDeliveryBody;

  /// No description provided for @cookSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'AI review summary'**
  String get cookSummaryTitle;

  /// No description provided for @cookSummaryFrom.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{From 1 verified order} other{From {count} verified orders}}'**
  String cookSummaryFrom(int count);

  /// No description provided for @cookNoSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'No summary yet'**
  String get cookNoSummaryTitle;

  /// No description provided for @cookNoSummaryBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll summarize reviews once a few customers have rated this kitchen.'**
  String get cookNoSummaryBody;

  /// No description provided for @cookTabMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get cookTabMenu;

  /// No description provided for @cookTabReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get cookTabReviews;

  /// No description provided for @cookTabAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get cookTabAbout;

  /// No description provided for @cookMenuEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No dishes available today'**
  String get cookMenuEmptyTitle;

  /// No description provided for @cookMenuEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Check back tomorrow.'**
  String get cookMenuEmptyBody;

  /// No description provided for @cookAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add {dish} to cart'**
  String cookAddToCart(String dish);

  /// No description provided for @cookAdded.
  ///
  /// In en, this message translates to:
  /// **'{dish} added to cart'**
  String cookAdded(String dish);

  /// No description provided for @cookAddLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached the limit for this dish'**
  String get cookAddLimit;

  /// No description provided for @cookAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add this dish. Please try again.'**
  String get cookAddFailed;

  /// No description provided for @cookContains.
  ///
  /// In en, this message translates to:
  /// **'Contains {allergen}'**
  String cookContains(String allergen);

  /// No description provided for @cookReviewsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get cookReviewsEmptyTitle;

  /// No description provided for @cookReviewsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Be the first to order and rate this kitchen.'**
  String get cookReviewsEmptyBody;

  /// No description provided for @cookReviewsError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load reviews.'**
  String get cookReviewsError;

  /// No description provided for @cookCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get cookCustomer;

  /// No description provided for @cookStarsLabel.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} out of 5'**
  String cookStarsLabel(int rating);

  /// No description provided for @cookAboutBio.
  ///
  /// In en, this message translates to:
  /// **'About the kitchen'**
  String get cookAboutBio;

  /// No description provided for @cookAboutAddress.
  ///
  /// In en, this message translates to:
  /// **'Kitchen location'**
  String get cookAboutAddress;

  /// No description provided for @cookAboutVerified.
  ///
  /// In en, this message translates to:
  /// **'Kitchen verified by Tabkha'**
  String get cookAboutVerified;

  /// No description provided for @cookAboutPledge.
  ///
  /// In en, this message translates to:
  /// **'Took the Tabkha hygiene pledge'**
  String get cookAboutPledge;

  /// No description provided for @cookViewCart.
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get cookViewCart;

  /// No description provided for @cookViewCartLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View cart, 1 item, {total}} other{View cart, {count} items, {total}}}'**
  String cookViewCartLabel(int count, String total);

  /// No description provided for @cookUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen unavailable'**
  String get cookUnavailableTitle;

  /// No description provided for @cookUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'This kitchen isn\'t taking orders on Tabkha right now.'**
  String get cookUnavailableBody;

  /// No description provided for @cookBrowseCooks.
  ///
  /// In en, this message translates to:
  /// **'Browse cooks'**
  String get cookBrowseCooks;

  /// No description provided for @cookErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this kitchen'**
  String get cookErrorBody;

  /// No description provided for @cookLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading kitchen'**
  String get cookLoading;

  /// No description provided for @cookTabWithCount.
  ///
  /// In en, this message translates to:
  /// **'{label} ({count})'**
  String cookTabWithCount(String label, int count);

  /// No description provided for @dishServingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 serving} other{{count} servings}}'**
  String dishServingsCount(int count);

  /// No description provided for @dishOpenCook.
  ///
  /// In en, this message translates to:
  /// **'Open {kitchen}'**
  String dishOpenCook(String kitchen);

  /// No description provided for @dishTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get dishTags;

  /// No description provided for @dishAllergenTitle.
  ///
  /// In en, this message translates to:
  /// **'Allergen notice'**
  String get dishAllergenTitle;

  /// No description provided for @dishAllergenBody.
  ///
  /// In en, this message translates to:
  /// **'Always check allergens before ordering. Prepared in a home kitchen.'**
  String get dishAllergenBody;

  /// No description provided for @dishNoAllergens.
  ///
  /// In en, this message translates to:
  /// **'The cook listed no allergens.'**
  String get dishNoAllergens;

  /// No description provided for @dishAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart • {total}'**
  String dishAddToCart(String total);

  /// No description provided for @dishSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out for today'**
  String get dishSoldOut;

  /// No description provided for @dishDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get dishDecrease;

  /// No description provided for @dishIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get dishIncrease;

  /// No description provided for @dishQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity {count}'**
  String dishQuantity(int count);

  /// No description provided for @dishAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{dish} added to cart} other{{count} × {dish} added to cart}}'**
  String dishAdded(int count, String dish);

  /// No description provided for @dishUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Dish unavailable'**
  String get dishUnavailableTitle;

  /// No description provided for @dishUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'This dish isn\'t available to order right now.'**
  String get dishUnavailableBody;

  /// No description provided for @dishErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this dish'**
  String get dishErrorBody;

  /// No description provided for @dishLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading dish'**
  String get dishLoading;

  /// No description provided for @adminBrand.
  ///
  /// In en, this message translates to:
  /// **'Tabkha Admin'**
  String get adminBrand;

  /// No description provided for @adminNavApplications.
  ///
  /// In en, this message translates to:
  /// **'Applications'**
  String get adminNavApplications;

  /// No description provided for @adminNavVendors.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get adminNavVendors;

  /// No description provided for @adminNavPromoCodes.
  ///
  /// In en, this message translates to:
  /// **'Promo codes'**
  String get adminNavPromoCodes;

  /// No description provided for @adminQueueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review home kitchens and food safety details'**
  String get adminQueueSubtitle;

  /// No description provided for @adminSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search applicant or kitchen name'**
  String get adminSearchHint;

  /// No description provided for @adminTabPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get adminTabPending;

  /// No description provided for @adminTabApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get adminTabApproved;

  /// No description provided for @adminTabRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get adminTabRejected;

  /// No description provided for @adminStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get adminStatusPending;

  /// No description provided for @adminStatusVerified.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get adminStatusVerified;

  /// No description provided for @adminStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get adminStatusRejected;

  /// No description provided for @adminStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get adminStatusSuspended;

  /// No description provided for @adminDishCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No dishes yet} =1{1 dish} other{{count} dishes}}'**
  String adminDishCount(int count);

  /// No description provided for @adminIdUploaded.
  ///
  /// In en, this message translates to:
  /// **'ID uploaded'**
  String get adminIdUploaded;

  /// No description provided for @adminIdMissing.
  ///
  /// In en, this message translates to:
  /// **'No ID photo'**
  String get adminIdMissing;

  /// No description provided for @adminUnknownApplicant.
  ///
  /// In en, this message translates to:
  /// **'Unknown applicant'**
  String get adminUnknownApplicant;

  /// No description provided for @adminEmptyPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'No pending applications'**
  String get adminEmptyPendingTitle;

  /// No description provided for @adminEmptyPendingBody.
  ///
  /// In en, this message translates to:
  /// **'All caught up! Every kitchen submission has been reviewed.'**
  String get adminEmptyPendingBody;

  /// No description provided for @adminViewApproved.
  ///
  /// In en, this message translates to:
  /// **'View approved kitchens'**
  String get adminViewApproved;

  /// No description provided for @adminEmptyApproved.
  ///
  /// In en, this message translates to:
  /// **'No approved kitchens yet'**
  String get adminEmptyApproved;

  /// No description provided for @adminEmptyRejected.
  ///
  /// In en, this message translates to:
  /// **'No rejected applications'**
  String get adminEmptyRejected;

  /// No description provided for @adminNoResults.
  ///
  /// In en, this message translates to:
  /// **'No applications match “{query}”'**
  String adminNoResults(String query);

  /// No description provided for @adminErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Unable to load applications'**
  String get adminErrorBody;

  /// No description provided for @adminLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading applications'**
  String get adminLoading;

  /// No description provided for @adminReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Application review'**
  String get adminReviewTitle;

  /// No description provided for @adminApplicant.
  ///
  /// In en, this message translates to:
  /// **'Applicant details'**
  String get adminApplicant;

  /// No description provided for @adminKitchenAddress.
  ///
  /// In en, this message translates to:
  /// **'Kitchen address'**
  String get adminKitchenAddress;

  /// No description provided for @adminIdTitle.
  ///
  /// In en, this message translates to:
  /// **'National ID'**
  String get adminIdTitle;

  /// No description provided for @adminIdPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private document'**
  String get adminIdPrivate;

  /// No description provided for @adminIdTapToReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap to reveal the ID photo'**
  String get adminIdTapToReveal;

  /// No description provided for @adminIdHide.
  ///
  /// In en, this message translates to:
  /// **'Hide ID photo'**
  String get adminIdHide;

  /// No description provided for @adminIdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'ID photo unavailable'**
  String get adminIdUnavailable;

  /// No description provided for @adminIdUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'It could not be loaded. Ask the cook to upload it again if needed.'**
  String get adminIdUnavailableBody;

  /// No description provided for @adminIdNone.
  ///
  /// In en, this message translates to:
  /// **'No ID photo uploaded'**
  String get adminIdNone;

  /// No description provided for @adminKitchenPhotos.
  ///
  /// In en, this message translates to:
  /// **'Kitchen photos'**
  String get adminKitchenPhotos;

  /// No description provided for @adminNoKitchenPhotos.
  ///
  /// In en, this message translates to:
  /// **'No kitchen photos uploaded'**
  String get adminNoKitchenPhotos;

  /// No description provided for @adminPledgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Hygiene pledge'**
  String get adminPledgeTitle;

  /// No description provided for @adminPledgeSigned.
  ///
  /// In en, this message translates to:
  /// **'The cook accepted the hygiene pledge'**
  String get adminPledgeSigned;

  /// No description provided for @adminPledgeMissing.
  ///
  /// In en, this message translates to:
  /// **'The cook has not accepted the hygiene pledge'**
  String get adminPledgeMissing;

  /// No description provided for @adminReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason (required if rejecting)'**
  String get adminReasonLabel;

  /// No description provided for @adminReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. The ID photo is blurry. Please upload a clear photo.'**
  String get adminReasonHint;

  /// No description provided for @adminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminApprove;

  /// No description provided for @adminReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminReject;

  /// No description provided for @adminCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get adminCancel;

  /// No description provided for @adminApproveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve {kitchen}?'**
  String adminApproveConfirmTitle(String kitchen);

  /// No description provided for @adminApproveConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The kitchen and its dishes become visible to customers, and the cook is notified.'**
  String get adminApproveConfirmBody;

  /// No description provided for @adminRejectConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject {kitchen}?'**
  String adminRejectConfirmTitle(String kitchen);

  /// No description provided for @adminRejectConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The cook is notified with your reason and can resubmit.'**
  String get adminRejectConfirmBody;

  /// No description provided for @adminApproved.
  ///
  /// In en, this message translates to:
  /// **'{kitchen} approved'**
  String adminApproved(String kitchen);

  /// No description provided for @adminRejected.
  ///
  /// In en, this message translates to:
  /// **'{kitchen} rejected'**
  String adminRejected(String kitchen);

  /// No description provided for @adminActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the decision. Please try again.'**
  String get adminActionFailed;

  /// No description provided for @adminRejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Rejection reason'**
  String get adminRejectionReason;

  /// No description provided for @adminNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Application not found'**
  String get adminNotFoundTitle;

  /// No description provided for @adminNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been removed.'**
  String get adminNotFoundBody;

  /// No description provided for @adminBackToQueue.
  ///
  /// In en, this message translates to:
  /// **'Back to applications'**
  String get adminBackToQueue;

  /// No description provided for @adminReviewError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this application'**
  String get adminReviewError;

  /// No description provided for @adminVendorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get adminVendorsTitle;

  /// No description provided for @adminVendorsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Home cooks on Tabkha'**
  String get adminVendorsSubtitle;

  /// No description provided for @adminActiveCooks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active cook} other{{count} active cooks}}'**
  String adminActiveCooks(int count);

  /// No description provided for @adminVendorsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search vendors by name or area'**
  String get adminVendorsSearchHint;

  /// No description provided for @adminTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get adminTabAll;

  /// No description provided for @adminTabVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get adminTabVerified;

  /// No description provided for @adminTabSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get adminTabSuspended;

  /// No description provided for @adminVendorsEmptyAll.
  ///
  /// In en, this message translates to:
  /// **'No vendors yet'**
  String get adminVendorsEmptyAll;

  /// No description provided for @adminVendorsEmptyVerified.
  ///
  /// In en, this message translates to:
  /// **'No verified kitchens'**
  String get adminVendorsEmptyVerified;

  /// No description provided for @adminVendorsEmptySuspended.
  ///
  /// In en, this message translates to:
  /// **'No suspended kitchens'**
  String get adminVendorsEmptySuspended;

  /// No description provided for @adminVendorsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No vendors match “{query}”'**
  String adminVendorsNoResults(String query);

  /// No description provided for @adminVendorsError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load vendors'**
  String get adminVendorsError;

  /// No description provided for @adminVendorsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading vendors'**
  String get adminVendorsLoading;

  /// No description provided for @adminCookId.
  ///
  /// In en, this message translates to:
  /// **'Cook ID: {id}'**
  String adminCookId(String id);

  /// No description provided for @adminRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get adminRating;

  /// No description provided for @adminCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get adminCapacity;

  /// No description provided for @adminCutoff.
  ///
  /// In en, this message translates to:
  /// **'Order cutoff'**
  String get adminCutoff;

  /// No description provided for @adminShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show details for {kitchen}'**
  String adminShowDetails(String kitchen);

  /// No description provided for @adminHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details for {kitchen}'**
  String adminHideDetails(String kitchen);

  /// No description provided for @adminSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend kitchen'**
  String get adminSuspend;

  /// No description provided for @adminReinstate.
  ///
  /// In en, this message translates to:
  /// **'Reinstate kitchen'**
  String get adminReinstate;

  /// No description provided for @adminSuspendConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Suspend {kitchen}?'**
  String adminSuspendConfirmTitle(String kitchen);

  /// No description provided for @adminSuspendConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Her kitchen and dishes are hidden from customers and she is notified. You can reinstate her later.'**
  String get adminSuspendConfirmBody;

  /// No description provided for @adminReinstateConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reinstate {kitchen}?'**
  String adminReinstateConfirmTitle(String kitchen);

  /// No description provided for @adminReinstateConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Her kitchen and dishes become visible to customers again and she is notified.'**
  String get adminReinstateConfirmBody;

  /// No description provided for @adminSuspended.
  ///
  /// In en, this message translates to:
  /// **'{kitchen} suspended'**
  String adminSuspended(String kitchen);

  /// No description provided for @adminReinstated.
  ///
  /// In en, this message translates to:
  /// **'{kitchen} reinstated'**
  String adminReinstated(String kitchen);

  /// No description provided for @adminPromoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discount vouchers for Tabkha customers'**
  String get adminPromoSubtitle;

  /// No description provided for @adminPromoCreateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Create promo code'**
  String get adminPromoCreateTooltip;

  /// No description provided for @adminPromoLive.
  ///
  /// In en, this message translates to:
  /// **'Live vouchers'**
  String get adminPromoLive;

  /// No description provided for @adminPromoOfTotal.
  ///
  /// In en, this message translates to:
  /// **'/ {total} total'**
  String adminPromoOfTotal(int total);

  /// No description provided for @adminPromoRedeemed.
  ///
  /// In en, this message translates to:
  /// **'Redeemed'**
  String get adminPromoRedeemed;

  /// No description provided for @adminPromoOrders.
  ///
  /// In en, this message translates to:
  /// **'orders'**
  String get adminPromoOrders;

  /// No description provided for @adminPromoSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by code'**
  String get adminPromoSearchHint;

  /// No description provided for @adminPromoFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminPromoFilterActive;

  /// No description provided for @adminPromoFilterInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get adminPromoFilterInactive;

  /// No description provided for @adminPromoActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminPromoActive;

  /// No description provided for @adminPromoInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get adminPromoInactive;

  /// No description provided for @adminPromoExhausted.
  ///
  /// In en, this message translates to:
  /// **'Exhausted'**
  String get adminPromoExhausted;

  /// No description provided for @adminPromoPercentOff.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off'**
  String adminPromoPercentOff(int percent);

  /// No description provided for @adminPromoUsesLeft.
  ///
  /// In en, this message translates to:
  /// **'Uses left: {left} of {max}'**
  String adminPromoUsesLeft(int left, int max);

  /// No description provided for @adminPromoRedeemedPct.
  ///
  /// In en, this message translates to:
  /// **'{percent}% redeemed'**
  String adminPromoRedeemedPct(int percent);

  /// No description provided for @adminPromoToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'{code} active'**
  String adminPromoToggleLabel(String code);

  /// No description provided for @adminPromoEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {code}'**
  String adminPromoEdit(String code);

  /// No description provided for @adminPromoEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No promo codes yet'**
  String get adminPromoEmptyTitle;

  /// No description provided for @adminPromoEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first discount voucher to welcome new customers.'**
  String get adminPromoEmptyBody;

  /// No description provided for @adminPromoCreateVoucher.
  ///
  /// In en, this message translates to:
  /// **'Create voucher'**
  String get adminPromoCreateVoucher;

  /// No description provided for @adminPromoEmptyFilter.
  ///
  /// In en, this message translates to:
  /// **'No codes in this list'**
  String get adminPromoEmptyFilter;

  /// No description provided for @adminPromoNoResults.
  ///
  /// In en, this message translates to:
  /// **'No codes match “{query}”'**
  String adminPromoNoResults(String query);

  /// No description provided for @adminPromoError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load promo codes'**
  String get adminPromoError;

  /// No description provided for @adminPromoLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading promo codes'**
  String get adminPromoLoading;

  /// No description provided for @adminPromoCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create promo code'**
  String get adminPromoCreateTitle;

  /// No description provided for @adminPromoCreateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Generate a discount voucher'**
  String get adminPromoCreateSubtitle;

  /// No description provided for @adminPromoEditSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The code itself can\'t be changed.'**
  String get adminPromoEditSubtitle;

  /// No description provided for @adminPromoCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get adminPromoCodeLabel;

  /// No description provided for @adminPromoCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. SUMMER20'**
  String get adminPromoCodeHint;

  /// No description provided for @adminPromoPercentLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount percent'**
  String get adminPromoPercentLabel;

  /// No description provided for @adminPromoPercentHint.
  ///
  /// In en, this message translates to:
  /// **'1–100'**
  String get adminPromoPercentHint;

  /// No description provided for @adminPromoMaxUsesLabel.
  ///
  /// In en, this message translates to:
  /// **'Maximum uses'**
  String get adminPromoMaxUsesLabel;

  /// No description provided for @adminPromoMaxUsesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 150'**
  String get adminPromoMaxUsesHint;

  /// No description provided for @adminPromoUsedSoFar.
  ///
  /// In en, this message translates to:
  /// **'Used so far: {count}'**
  String adminPromoUsedSoFar(int count);

  /// No description provided for @adminPromoCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create code'**
  String get adminPromoCreateButton;

  /// No description provided for @adminPromoSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get adminPromoSave;

  /// No description provided for @adminPromoErrCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a code'**
  String get adminPromoErrCodeRequired;

  /// No description provided for @adminPromoErrCodeFormat.
  ///
  /// In en, this message translates to:
  /// **'Use 3–20 letters or digits, no spaces'**
  String get adminPromoErrCodeFormat;

  /// No description provided for @adminPromoErrCodeTaken.
  ///
  /// In en, this message translates to:
  /// **'This code already exists'**
  String get adminPromoErrCodeTaken;

  /// No description provided for @adminPromoErrPercent.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 100'**
  String get adminPromoErrPercent;

  /// No description provided for @adminPromoErrMaxUses.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 100,000'**
  String get adminPromoErrMaxUses;

  /// No description provided for @adminPromoErrBelowUsed.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be less than the {count} uses so far'**
  String adminPromoErrBelowUsed(int count);

  /// No description provided for @adminPromoCreated.
  ///
  /// In en, this message translates to:
  /// **'{code} created'**
  String adminPromoCreated(String code);

  /// No description provided for @adminPromoSaved.
  ///
  /// In en, this message translates to:
  /// **'{code} saved'**
  String adminPromoSaved(String code);

  /// No description provided for @adminPromoActivated.
  ///
  /// In en, this message translates to:
  /// **'{code} activated'**
  String adminPromoActivated(String code);

  /// No description provided for @adminPromoDeactivated.
  ///
  /// In en, this message translates to:
  /// **'{code} deactivated'**
  String adminPromoDeactivated(String code);

  /// No description provided for @cookOrdersKitchenLabel.
  ///
  /// In en, this message translates to:
  /// **'TABKHA KITCHEN'**
  String get cookOrdersKitchenLabel;

  /// No description provided for @cookOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get cookOrdersTitle;

  /// No description provided for @cookOrdersDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get cookOrdersDishes;

  /// No description provided for @cookOrdersVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified kitchen'**
  String get cookOrdersVerified;

  /// No description provided for @cookOrdersNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get cookOrdersNew;

  /// No description provided for @cookOrdersActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get cookOrdersActive;

  /// No description provided for @cookOrdersDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cookOrdersDone;

  /// No description provided for @cookOrdersNewHint.
  ///
  /// In en, this message translates to:
  /// **'A fresh homestyle request! Review the order to accept it or decline.'**
  String get cookOrdersNewHint;

  /// No description provided for @cookOrdersEmptyNew.
  ///
  /// In en, this message translates to:
  /// **'No new orders yet'**
  String get cookOrdersEmptyNew;

  /// No description provided for @cookOrdersEmptyActive.
  ///
  /// In en, this message translates to:
  /// **'No active orders'**
  String get cookOrdersEmptyActive;

  /// No description provided for @cookOrdersEmptyDone.
  ///
  /// In en, this message translates to:
  /// **'No finished orders yet'**
  String get cookOrdersEmptyDone;

  /// No description provided for @cookOrdersEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Orders appear here automatically as your kitchen receives and completes them.'**
  String get cookOrdersEmptyHint;

  /// No description provided for @cookOrdersLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load live orders. Check your connection and try again.'**
  String get cookOrdersLoadError;

  /// No description provided for @cookOrdersRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get cookOrdersRetry;

  /// No description provided for @cookOrdersViewOrders.
  ///
  /// In en, this message translates to:
  /// **'View orders'**
  String get cookOrdersViewOrders;

  /// No description provided for @cookOrdersAddDish.
  ///
  /// In en, this message translates to:
  /// **'Add dish'**
  String get cookOrdersAddDish;

  /// No description provided for @cookOrdersGreeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String cookOrdersGreeting(String name);

  /// No description provided for @cookOrdersWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new orders waiting} =1{1 new order waiting} other{{count} new orders waiting}}'**
  String cookOrdersWaiting(int count);

  /// No description provided for @cookOrdersActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No orders in progress} =1{1 order in progress} other{{count} orders in progress}}'**
  String cookOrdersActiveCount(int count);

  /// No description provided for @cookOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order #{id}'**
  String cookOrderNumber(String id);

  /// No description provided for @cookOrderDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get cookOrderDetailsTitle;

  /// No description provided for @cookOrderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Placed'**
  String get cookOrderPlaced;

  /// No description provided for @cookOrderAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get cookOrderAccepted;

  /// No description provided for @cookOrderPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get cookOrderPreparing;

  /// No description provided for @cookOrderReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get cookOrderReady;

  /// No description provided for @cookOrderOutForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get cookOrderOutForDelivery;

  /// No description provided for @cookOrderPickedUp.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get cookOrderPickedUp;

  /// No description provided for @cookOrderDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get cookOrderDelivered;

  /// No description provided for @cookOrderRated.
  ///
  /// In en, this message translates to:
  /// **'Rated'**
  String get cookOrderRated;

  /// No description provided for @cookOrderRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get cookOrderRejected;

  /// No description provided for @cookOrderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cookOrderCancelled;

  /// No description provided for @cookOrderAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get cookOrderAccept;

  /// No description provided for @cookOrderReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get cookOrderReject;

  /// No description provided for @cookOrderStartPreparing.
  ///
  /// In en, this message translates to:
  /// **'Start preparing'**
  String get cookOrderStartPreparing;

  /// No description provided for @cookOrderMarkReady.
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get cookOrderMarkReady;

  /// No description provided for @cookOrderDispatch.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get cookOrderDispatch;

  /// No description provided for @cookOrderPickUp.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get cookOrderPickUp;

  /// No description provided for @cookOrderMarkDelivered.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered'**
  String get cookOrderMarkDelivered;

  /// No description provided for @cookOrderUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating order…'**
  String get cookOrderUpdating;

  /// No description provided for @cookOrderNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not update the order. Check your connection, then try the action again.'**
  String get cookOrderNetworkError;

  /// No description provided for @cookOrderStaleError.
  ///
  /// In en, this message translates to:
  /// **'This order has changed. Check its latest status before trying again.'**
  String get cookOrderStaleError;

  /// No description provided for @cookOrderPermissionError.
  ///
  /// In en, this message translates to:
  /// **'A verified kitchen account is required to manage these orders.'**
  String get cookOrderPermissionError;

  /// No description provided for @cookOrderMissing.
  ///
  /// In en, this message translates to:
  /// **'This order was not found or is unavailable to your kitchen.'**
  String get cookOrderMissing;

  /// No description provided for @cookOrderUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Could not update the order. Please try again.'**
  String get cookOrderUpdateError;

  /// No description provided for @cookOrderRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject order #{id}?'**
  String cookOrderRejectTitle(String id);

  /// No description provided for @cookOrderRejectBody.
  ///
  /// In en, this message translates to:
  /// **'The order will be marked as rejected. You cannot undo this action.'**
  String get cookOrderRejectBody;

  /// No description provided for @cookOrderRejectCardNote.
  ///
  /// In en, this message translates to:
  /// **'Rejecting this order does not automatically refund its card payment.'**
  String get cookOrderRejectCardNote;

  /// No description provided for @cookOrderKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get cookOrderKeep;

  /// No description provided for @cookOrderDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cook delivers'**
  String get cookOrderDelivery;

  /// No description provided for @cookOrderPickup.
  ///
  /// In en, this message translates to:
  /// **'Customer pickup'**
  String get cookOrderPickup;

  /// No description provided for @cookOrderCardPayment.
  ///
  /// In en, this message translates to:
  /// **'Paid online'**
  String get cookOrderCardPayment;

  /// No description provided for @cookOrderCashPayment.
  ///
  /// In en, this message translates to:
  /// **'Cash on handoff'**
  String get cookOrderCashPayment;

  /// No description provided for @cookOrderTotal.
  ///
  /// In en, this message translates to:
  /// **'Order total'**
  String get cookOrderTotal;

  /// No description provided for @cookOrderViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get cookOrderViewDetails;

  /// No description provided for @cookOrderItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ordered dishes'**
  String get cookOrderItemsTitle;

  /// No description provided for @cookOrderSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Items subtotal'**
  String get cookOrderSubtotal;

  /// No description provided for @cookOrderPromo.
  ///
  /// In en, this message translates to:
  /// **'Promo code: {code}'**
  String cookOrderPromo(String code);

  /// No description provided for @cookOrderCommission.
  ///
  /// In en, this message translates to:
  /// **'Platform commission'**
  String get cookOrderCommission;

  /// No description provided for @cookOrderTimeline.
  ///
  /// In en, this message translates to:
  /// **'Preparation timeline'**
  String get cookOrderTimeline;

  /// No description provided for @cookOrderFinished.
  ///
  /// In en, this message translates to:
  /// **'This order is finished. No further actions are available.'**
  String get cookOrderFinished;

  /// No description provided for @trackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Order tracking'**
  String get trackingTitle;

  /// No description provided for @trackingTrackOrder.
  ///
  /// In en, this message translates to:
  /// **'Track order'**
  String get trackingTrackOrder;

  /// No description provided for @trackingUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates automatically'**
  String get trackingUpdates;

  /// No description provided for @trackingLargeText.
  ///
  /// In en, this message translates to:
  /// **'Large text enabled'**
  String get trackingLargeText;

  /// No description provided for @trackingDetails.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get trackingDetails;

  /// No description provided for @trackingDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cook delivery'**
  String get trackingDelivery;

  /// No description provided for @trackingPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup from the kitchen'**
  String get trackingPickup;

  /// No description provided for @trackingPaidOnline.
  ///
  /// In en, this message translates to:
  /// **'Paid online'**
  String get trackingPaidOnline;

  /// No description provided for @trackingCash.
  ///
  /// In en, this message translates to:
  /// **'Cash on handoff'**
  String get trackingCash;

  /// No description provided for @trackingTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get trackingTotal;

  /// No description provided for @trackingCancelHint.
  ///
  /// In en, this message translates to:
  /// **'You can cancel only before the kitchen accepts your order.'**
  String get trackingCancelHint;

  /// No description provided for @trackingFindCooks.
  ///
  /// In en, this message translates to:
  /// **'Browse kitchens'**
  String get trackingFindCooks;

  /// No description provided for @trackingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This order was not found or is unavailable to your account.'**
  String get trackingUnavailable;

  /// No description provided for @trackingLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your order. Check your connection and try again.'**
  String get trackingLoadError;

  /// No description provided for @trackingRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get trackingRetry;

  /// No description provided for @trackingBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get trackingBackHome;

  /// No description provided for @trackingCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order?'**
  String get trackingCancelTitle;

  /// No description provided for @trackingCancelBody.
  ///
  /// In en, this message translates to:
  /// **'We’ll cancel your order if the kitchen hasn’t accepted it yet. This cannot be undone.'**
  String get trackingCancelBody;

  /// No description provided for @trackingCardRefundNote.
  ///
  /// In en, this message translates to:
  /// **'Cancelling or rejecting an order does not automatically refund its card payment.'**
  String get trackingCardRefundNote;

  /// No description provided for @trackingKeepOrder.
  ///
  /// In en, this message translates to:
  /// **'Keep my order'**
  String get trackingKeepOrder;

  /// No description provided for @trackingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get trackingCancel;

  /// No description provided for @trackingCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get trackingCancelling;

  /// No description provided for @trackingNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel your order. Check your connection, then try again.'**
  String get trackingNetworkError;

  /// No description provided for @trackingStaleError.
  ///
  /// In en, this message translates to:
  /// **'Your order has changed. Cancellation is available only before the kitchen accepts it.'**
  String get trackingStaleError;

  /// No description provided for @trackingCancelError.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel your order. Please try again.'**
  String get trackingCancelError;

  /// No description provided for @trackingKitchen.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen'**
  String get trackingKitchen;

  /// No description provided for @trackingViewKitchen.
  ///
  /// In en, this message translates to:
  /// **'View kitchen'**
  String get trackingViewKitchen;

  /// No description provided for @trackingPlacedHint.
  ///
  /// In en, this message translates to:
  /// **'Your order is waiting for the kitchen to accept it.'**
  String get trackingPlacedHint;

  /// No description provided for @trackingAcceptedHint.
  ///
  /// In en, this message translates to:
  /// **'The kitchen has accepted your order.'**
  String get trackingAcceptedHint;

  /// No description provided for @trackingPreparingHint.
  ///
  /// In en, this message translates to:
  /// **'The kitchen is preparing your meal.'**
  String get trackingPreparingHint;

  /// No description provided for @trackingReadyPickupHint.
  ///
  /// In en, this message translates to:
  /// **'Your meal is ready to collect from the kitchen.'**
  String get trackingReadyPickupHint;

  /// No description provided for @trackingReadyDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Your meal is ready and waiting to leave the kitchen.'**
  String get trackingReadyDeliveryHint;

  /// No description provided for @trackingDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Your order is on its way to you.'**
  String get trackingDeliveryHint;

  /// No description provided for @trackingPickedUpHint.
  ///
  /// In en, this message translates to:
  /// **'Your order has been collected from the kitchen.'**
  String get trackingPickedUpHint;

  /// No description provided for @trackingDeliveredHint.
  ///
  /// In en, this message translates to:
  /// **'Your order is complete. Thank you for choosing home cooking.'**
  String get trackingDeliveredHint;

  /// No description provided for @trackingRejectedHint.
  ///
  /// In en, this message translates to:
  /// **'The kitchen could not accept this order.'**
  String get trackingRejectedHint;

  /// No description provided for @trackingCancelledHint.
  ///
  /// In en, this message translates to:
  /// **'This order has been cancelled.'**
  String get trackingCancelledHint;

  /// No description provided for @trackingRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Order not accepted'**
  String get trackingRejectedTitle;

  /// No description provided for @trackingEnjoyMeal.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your meal!'**
  String get trackingEnjoyMeal;

  /// No description provided for @trackingDeliveredAt.
  ///
  /// In en, this message translates to:
  /// **'Delivered at {time}'**
  String trackingDeliveredAt(String time);

  /// No description provided for @trackingNoCashDue.
  ///
  /// In en, this message translates to:
  /// **'No cash payment is due for this order.'**
  String get trackingNoCashDue;

  /// No description provided for @trackingHistory.
  ///
  /// In en, this message translates to:
  /// **'Order history'**
  String get trackingHistory;

  /// No description provided for @trackingProgress.
  ///
  /// In en, this message translates to:
  /// **'Order progress'**
  String get trackingProgress;

  /// No description provided for @trackingCurrentStage.
  ///
  /// In en, this message translates to:
  /// **'Current stage'**
  String get trackingCurrentStage;

  /// No description provided for @trackingActiveLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your active orders.'**
  String get trackingActiveLoadError;

  /// No description provided for @trackingActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Your active order'**
  String get trackingActiveTitle;

  /// No description provided for @mockCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo checkout'**
  String get mockCheckoutTitle;

  /// No description provided for @mockCheckoutBody.
  ///
  /// In en, this message translates to:
  /// **'Orders are saved on this device only. Cash and card payments are simulated; no money is taken.'**
  String get mockCheckoutBody;

  /// No description provided for @mockReloadOrders.
  ///
  /// In en, this message translates to:
  /// **'Reload sample orders'**
  String get mockReloadOrders;

  /// No description provided for @mockReloadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sample orders reloaded. Your other orders were kept.'**
  String get mockReloadSuccess;

  /// No description provided for @mockReloadError.
  ///
  /// In en, this message translates to:
  /// **'Could not reload sample orders. Please try again.'**
  String get mockReloadError;

  /// No description provided for @cookOrderAuthError.
  ///
  /// In en, this message translates to:
  /// **'The order request could not be authenticated. Sign in again and retry.'**
  String get cookOrderAuthError;

  /// No description provided for @cookOrderActionPermissionError.
  ///
  /// In en, this message translates to:
  /// **'This account cannot update this order. Check that you are signed in as the verified kitchen that owns it.'**
  String get cookOrderActionPermissionError;

  /// No description provided for @homeDietDessert.
  ///
  /// In en, this message translates to:
  /// **'Desserts'**
  String get homeDietDessert;

  /// No description provided for @homePersonalize.
  ///
  /// In en, this message translates to:
  /// **'Personalize'**
  String get homePersonalize;

  /// No description provided for @filtersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersTitle;

  /// No description provided for @filtersActive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None active} =1{1 active} other{{count} active}}'**
  String filtersActive(int count);

  /// No description provided for @filtersReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filtersReset;

  /// No description provided for @filtersExclude.
  ///
  /// In en, this message translates to:
  /// **'Exclude allergens'**
  String get filtersExclude;

  /// No description provided for @filtersExcluded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 excluded} other{{count} excluded}}'**
  String filtersExcluded(int count);

  /// No description provided for @filtersPriceAny.
  ///
  /// In en, this message translates to:
  /// **'Any price'**
  String get filtersPriceAny;

  /// No description provided for @filtersPriceFrom.
  ///
  /// In en, this message translates to:
  /// **'From {min} EGP'**
  String filtersPriceFrom(String min);

  /// No description provided for @filtersPriceBetween.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max} EGP'**
  String filtersPriceBetween(String min, String max);

  /// No description provided for @filtersPriceMaxEnd.
  ///
  /// In en, this message translates to:
  /// **'{price}+ EGP'**
  String filtersPriceMaxEnd(String price);

  /// No description provided for @filtersMinRating.
  ///
  /// In en, this message translates to:
  /// **'Minimum rating'**
  String get filtersMinRating;

  /// No description provided for @filtersRatingAny.
  ///
  /// In en, this message translates to:
  /// **'Any rating'**
  String get filtersRatingAny;

  /// No description provided for @filtersRatingAtLeast.
  ///
  /// In en, this message translates to:
  /// **'{rating} & above'**
  String filtersRatingAtLeast(String rating);

  /// No description provided for @filtersStarLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star and up} other{{count} stars and up}}'**
  String filtersStarLabel(int count);

  /// No description provided for @filtersMaxDistance.
  ///
  /// In en, this message translates to:
  /// **'Max distance'**
  String get filtersMaxDistance;

  /// No description provided for @filtersShowResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No results} =1{Show 1 result} other{Show {count} results}}'**
  String filtersShowResults(int count);

  /// No description provided for @filtersMyPreferences.
  ///
  /// In en, this message translates to:
  /// **'Dietary preferences'**
  String get filtersMyPreferences;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search & Filters'**
  String get searchTitle;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// No description provided for @searchTabDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get searchTabDishes;

  /// No description provided for @searchTabCooks.
  ///
  /// In en, this message translates to:
  /// **'Cooks'**
  String get searchTabCooks;

  /// No description provided for @searchFiltersButton.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Filters} other{Filters ({count})}}'**
  String searchFiltersButton(int count);

  /// No description provided for @searchSort.
  ///
  /// In en, this message translates to:
  /// **'Sort: {order}'**
  String searchSort(String order);

  /// No description provided for @searchSortNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get searchSortNearest;

  /// No description provided for @searchSortRating.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get searchSortRating;

  /// No description provided for @searchSortPrice.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get searchSortPrice;

  /// No description provided for @searchMatchesTaste.
  ///
  /// In en, this message translates to:
  /// **'Matches your taste'**
  String get searchMatchesTaste;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another word or reset the filters.'**
  String get searchEmptyBody;

  /// No description provided for @searchError.
  ///
  /// In en, this message translates to:
  /// **'Unable to search right now'**
  String get searchError;

  /// No description provided for @searchLoading.
  ///
  /// In en, this message translates to:
  /// **'Searching'**
  String get searchLoading;

  /// No description provided for @searchResultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No results} =1{1 result} other{{count} results}}'**
  String searchResultsCount(int count);

  /// No description provided for @prefsTitle.
  ///
  /// In en, this message translates to:
  /// **'Dietary Preferences'**
  String get prefsTitle;

  /// No description provided for @prefsHeaderBadge.
  ///
  /// In en, this message translates to:
  /// **'Custom curation'**
  String get prefsHeaderBadge;

  /// No description provided for @prefsHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Personalize your kitchen table'**
  String get prefsHeaderTitle;

  /// No description provided for @prefsHeaderBody.
  ///
  /// In en, this message translates to:
  /// **'We use this to personalize your For You picks and filter verified dishes to your lifestyle.'**
  String get prefsHeaderBody;

  /// No description provided for @prefsPreferTitle.
  ///
  /// In en, this message translates to:
  /// **'I prefer'**
  String get prefsPreferTitle;

  /// No description provided for @prefsPreferBody.
  ///
  /// In en, this message translates to:
  /// **'Select dishes you often crave. These only personalize your picks.'**
  String get prefsPreferBody;

  /// No description provided for @prefsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None selected} =1{1 selected} other{{count} selected}}'**
  String prefsSelected(int count);

  /// No description provided for @prefsAvoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Avoid allergens'**
  String get prefsAvoidTitle;

  /// No description provided for @prefsAvoidBody.
  ///
  /// In en, this message translates to:
  /// **'Dishes containing these are hidden.'**
  String get prefsAvoidBody;

  /// No description provided for @prefsFlagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None} =1{1 flagged} other{{count} flagged}}'**
  String prefsFlagged(int count);

  /// No description provided for @prefsBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget per meal'**
  String get prefsBudgetTitle;

  /// No description provided for @prefsBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Shows dishes in this price range.'**
  String get prefsBudgetBody;

  /// No description provided for @prefsDistanceTitle.
  ///
  /// In en, this message translates to:
  /// **'How far I will travel'**
  String get prefsDistanceTitle;

  /// No description provided for @prefsDistanceBody.
  ///
  /// In en, this message translates to:
  /// **'Cooks further away are hidden by default.'**
  String get prefsDistanceBody;

  /// No description provided for @prefsSave.
  ///
  /// In en, this message translates to:
  /// **'Save preferences'**
  String get prefsSave;

  /// No description provided for @prefsSaved.
  ///
  /// In en, this message translates to:
  /// **'Preferences saved'**
  String get prefsSaved;

  /// No description provided for @prefsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your preferences. Please try again.'**
  String get prefsSaveFailed;

  /// No description provided for @prefsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your preferences'**
  String get prefsLoadError;

  /// No description provided for @prefsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading preferences'**
  String get prefsLoading;

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate Order'**
  String get rateTitle;

  /// No description provided for @rateOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order #{number}'**
  String rateOrderNumber(String number);

  /// No description provided for @rateItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item ({names})} other{{count} items ({names})}}'**
  String rateItems(int count, String names);

  /// No description provided for @rateDeliveredAt.
  ///
  /// In en, this message translates to:
  /// **'Delivered {when}'**
  String rateDeliveredAt(String when);

  /// No description provided for @rateQuestion.
  ///
  /// In en, this message translates to:
  /// **'How was your meal?'**
  String get rateQuestion;

  /// No description provided for @rateStar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String rateStar(int count);

  /// No description provided for @rateLabel1.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get rateLabel1;

  /// No description provided for @rateLabel2.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get rateLabel2;

  /// No description provided for @rateLabel3.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get rateLabel3;

  /// No description provided for @rateLabel4.
  ///
  /// In en, this message translates to:
  /// **'Very good'**
  String get rateLabel4;

  /// No description provided for @rateLabel5.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get rateLabel5;

  /// No description provided for @rateLabelWithScore.
  ///
  /// In en, this message translates to:
  /// **'{label} ({rating}/5)'**
  String rateLabelWithScore(String label, int rating);

  /// No description provided for @rateTapToRate.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate'**
  String get rateTapToRate;

  /// No description provided for @rateLikedMost.
  ///
  /// In en, this message translates to:
  /// **'What did you like most?'**
  String get rateLikedMost;

  /// No description provided for @rateChipTasty.
  ///
  /// In en, this message translates to:
  /// **'Tasty'**
  String get rateChipTasty;

  /// No description provided for @rateChipOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get rateChipOnTime;

  /// No description provided for @rateChipGoodPortion.
  ///
  /// In en, this message translates to:
  /// **'Good portion'**
  String get rateChipGoodPortion;

  /// No description provided for @rateChipFresh.
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get rateChipFresh;

  /// No description provided for @rateChipWellPacked.
  ///
  /// In en, this message translates to:
  /// **'Well packed'**
  String get rateChipWellPacked;

  /// No description provided for @rateCommentLabel.
  ///
  /// In en, this message translates to:
  /// **'Tell others about your meal...'**
  String get rateCommentLabel;

  /// No description provided for @rateCommentHint.
  ///
  /// In en, this message translates to:
  /// **'What did you enjoy? Anything to improve?'**
  String get rateCommentHint;

  /// No description provided for @ratePublic.
  ///
  /// In en, this message translates to:
  /// **'Public feedback'**
  String get ratePublic;

  /// No description provided for @rateHelps.
  ///
  /// In en, this message translates to:
  /// **'Your honest feedback helps {cook} and your neighbors.'**
  String rateHelps(String cook);

  /// No description provided for @rateSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit review'**
  String get rateSubmit;

  /// No description provided for @rateSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your review. Please try again.'**
  String get rateSubmitFailed;

  /// No description provided for @rateThanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your review!'**
  String get rateThanksTitle;

  /// No description provided for @rateThanksBody.
  ///
  /// In en, this message translates to:
  /// **'Your review has been published and helps the Tabkha community grow.'**
  String get rateThanksBody;

  /// No description provided for @rateBackToOrder.
  ///
  /// In en, this message translates to:
  /// **'Back to order'**
  String get rateBackToOrder;

  /// No description provided for @rateReviewedTitle.
  ///
  /// In en, this message translates to:
  /// **'You reviewed this order'**
  String get rateReviewedTitle;

  /// No description provided for @rateNotDeliveredTitle.
  ///
  /// In en, this message translates to:
  /// **'Not ready to rate yet'**
  String get rateNotDeliveredTitle;

  /// No description provided for @rateNotDeliveredBody.
  ///
  /// In en, this message translates to:
  /// **'You can rate this order once it\'s delivered.'**
  String get rateNotDeliveredBody;

  /// No description provided for @rateNotYoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Order unavailable'**
  String get rateNotYoursTitle;

  /// No description provided for @rateNotYoursBody.
  ///
  /// In en, this message translates to:
  /// **'You can only rate your own orders.'**
  String get rateNotYoursBody;

  /// No description provided for @rateLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this order'**
  String get rateLoadError;

  /// No description provided for @rateLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading order'**
  String get rateLoading;

  /// No description provided for @rateThisOrder.
  ///
  /// In en, this message translates to:
  /// **'Rate this order'**
  String get rateThisOrder;

  /// No description provided for @rateYouRated.
  ///
  /// In en, this message translates to:
  /// **'You rated this order'**
  String get rateYouRated;

  /// No description provided for @rateView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get rateView;

  /// No description provided for @dishChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get dishChangePhoto;

  /// No description provided for @onboardingLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Pin your kitchen'**
  String get onboardingLocationTitle;

  /// No description provided for @onboardingLocationSub.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to drop a pin on your kitchen. Customers within 10 km will find you.'**
  String get onboardingLocationSub;

  /// No description provided for @onboardingLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to place your pin'**
  String get onboardingLocationHint;

  /// No description provided for @onboardingLocationUse.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get onboardingLocationUse;

  /// No description provided for @onboardingLocationFinding.
  ///
  /// In en, this message translates to:
  /// **'Finding the address…'**
  String get onboardingLocationFinding;

  /// No description provided for @onboardingLocationPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned location ({lat}, {lng})'**
  String onboardingLocationPinned(String lat, String lng);

  /// No description provided for @onboardingLocationAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Your kitchen address'**
  String get onboardingLocationAddressLabel;

  /// No description provided for @onboardingLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t get your location. Turn on Location on your phone, or tap the map.'**
  String get onboardingLocationUnavailable;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @darkModeSub.
  ///
  /// In en, this message translates to:
  /// **'Easier on the eyes in low light.'**
  String get darkModeSub;

  /// No description provided for @mapFartherLegend.
  ///
  /// In en, this message translates to:
  /// **'Grey pins are farther than {km} km'**
  String mapFartherLegend(int km);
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
