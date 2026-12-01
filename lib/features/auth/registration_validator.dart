import '../../core/models/enums.dart';

/// Returns an error key (to be localized) or null when valid.
class RegistrationValidator {
  RegistrationValidator._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'emailRequired';
    return _email.hasMatch(v.trim()) ? null : 'emailInvalid';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'passwordRequired';
    return v.length >= 8 ? null : 'passwordTooShort';
  }

  static String? confirmPassword(String? pw, String? confirm) =>
      pw == confirm ? null : 'confirmMismatch';

  static String? terms(bool accepted) => accepted ? null : 'termsRequired';

  static String? name(String? v) =>
      (v == null || v.trim().isEmpty) ? 'nameRequired' : null;

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'phoneRequired';
    return RegExp(r'^\+?\d{8,15}$').hasMatch(v.trim()) ? null : 'phoneInvalid';
  }

  /// Only customer and cook can be chosen at sign-up; admin never.
  static String? role(UserRole? v) {
    if (v == null) return 'roleRequired';
    return v == UserRole.admin ? 'roleNotAllowed' : null;
  }
}
