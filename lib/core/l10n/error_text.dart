import 'app_localizations.dart';

/// Maps validator error keys (see RegistrationValidator) to localized text.
String? validationMessage(AppLocalizations l, String? key) {
  switch (key) {
    case null:
      return null;
    case 'emailRequired':
      return l.emailRequired;
    case 'emailInvalid':
      return l.emailInvalid;
    case 'passwordRequired':
      return l.passwordRequired;
    case 'passwordTooShort':
      return l.passwordTooShort;
    case 'nameRequired':
      return l.nameRequired;
    case 'phoneRequired':
      return l.phoneRequired;
    case 'phoneInvalid':
      return l.phoneInvalid;
    case 'roleRequired':
      return l.roleRequired;
    case 'roleNotAllowed':
      return l.roleNotAllowed;
    case 'confirmMismatch':
      return l.confirmMismatch;
    case 'termsRequired':
      return l.termsRequired;
    case 'kitchenNameRequired':
      return l.kitchenNameRequired;
    case 'addressRequired':
      return l.addressRequired;
    case 'idPhotoRequired':
      return l.idPhotoRequired;
    case 'kitchenPhotosRequired':
      return l.kitchenPhotosRequired;
    case 'hygienePledgeRequired':
      return l.hygienePledgeRequired;
    case 'dishNameRequired':
      return l.dishNameRequired;
    case 'dishPriceInvalid':
      return l.dishPriceInvalid;
    case 'dishServingsInvalid':
      return l.dishServingsInvalid;
    default:
      return l.errGeneric;
  }
}

/// Maps Firebase-style auth error codes to localized text.
String authErrorMessage(AppLocalizations l, String code) {
  switch (code) {
    case 'email-already-in-use':
      return l.errEmailInUse;
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-email':
      return l.errInvalidCredentials;
    case 'too-many-requests':
      return l.errTooManyRequests;
    case 'network-request-failed':
      return l.errNetwork;
    default:
      return l.errGeneric;
  }
}
