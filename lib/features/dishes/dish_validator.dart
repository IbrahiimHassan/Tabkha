/// Returns an error key (localized by `validationMessage`) or null when valid.
class DishValidator {
  DishValidator._();

  /// At least one of the two names is required.
  static String? names(String en, String ar) =>
      (en.trim().isEmpty && ar.trim().isEmpty) ? 'dishNameRequired' : null;

  static String? price(String? v) {
    final n = double.tryParse((v ?? '').trim());
    return (n == null || n <= 0 || n.isNaN || n.isInfinite) ? 'dishPriceInvalid' : null;
  }

  static String? servings(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 1) ? 'dishServingsInvalid' : null;
  }
}
