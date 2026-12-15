import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Baladi Hearth" design tokens (from the Stitch design system).
///
/// Every colour is a getter that follows [dark]. The app sets [dark] from the
/// Dark mode setting and rebuilds, so screens never need to know which mode is
/// on. Because they are getters, these can't be used in `const` expressions.
class AppColors {
  AppColors._();

  /// True while the dark palette is active (Settings -> Appearance -> Dark mode).
  static bool dark = false;

  static Color _pick(int light, int night) => Color(dark ? night : light);

  static Color get primary => _pick(0xFF005235, 0xFF2F8F65);
  static Color get herb => _pick(0xFF1F6B4A, 0xFF4BB88A);
  static const saffron = Color(0xFFF4A62A);
  static const saffronContainer = Color(0xFFFEAE32);
  static Color get background => _pick(0xFFEFFDF3, 0xFF0F1A14);
  static Color get surfaceLow => _pick(0xFFE9F7ED, 0xFF16231C);
  static Color get surface => _pick(0xFFE3F1E8, 0xFF1D2D24);

  /// Cards, sheets and text fields: white in light mode.
  static Color get card => _pick(0xFFFFFFFF, 0xFF1A271F);
  static Color get onSurface => _pick(0xFF121E18, 0xFFE2EFE6);
  static Color get onSurfaceVariant => _pick(0xFF3F4942, 0xFFB5C2B9);
  static Color get outline => _pick(0xFF6F7972, 0xFF86938B);
  static Color get outlineVariant => _pick(0xFFBFC9C0, 0xFF3A4A41);
  static Color get mint => _pick(0xFFA8F3C8, 0xFF1F5A40);
  static Color get error => _pick(0xFFBA1A1A, 0xFFFFB4AB);
  static Color get errorContainer => _pick(0xFFFFDAD6, 0xFF5C1F1B);
}

class AppTheme {
  AppTheme._();

  /// [useGoogleFonts] is false in tests (no network font fetching).
  static ThemeData light({bool useGoogleFonts = true}) =>
      _build(useGoogleFonts, Brightness.light);

  /// The dark theme; call after [AppColors.dark] is set to true.
  static ThemeData dark({bool useGoogleFonts = true}) =>
      _build(useGoogleFonts, Brightness.dark);

  static ThemeData _build(bool useGoogleFonts, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: AppColors.herb,
      primary: AppColors.primary,
      secondary: AppColors.saffronContainer,
      error: AppColors.error,
      surface: AppColors.background,
      onSurface: AppColors.onSurface,
    );
    // Poppins for Latin, Cairo for Arabic (design system typography).
    final poppins = useGoogleFonts ? GoogleFonts.poppins().fontFamily : null;
    final cairo = useGoogleFonts ? GoogleFonts.cairo().fontFamily : null;
    final plain = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: poppins,
      fontFamilyFallback: cairo == null ? null : [cairo],
    );
    final base = plain.copyWith(
      textTheme: plain.textTheme.apply(
        bodyColor: AppColors.onSurface,
        displayColor: AppColors.onSurface,
      ),
      // Dark mode: the surfaces Material draws itself follow the palette too.
      // (Light keeps the defaults it always had.)
      appBarTheme: brightness == Brightness.dark
          ? AppBarTheme(
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              foregroundColor: AppColors.onSurface,
            )
          : null,
      cardTheme: brightness == Brightness.dark
          ? CardThemeData(
              color: AppColors.card,
              surfaceTintColor: Colors.transparent,
            )
          : null,
      dialogTheme: brightness == Brightness.dark
          ? DialogThemeData(
              backgroundColor: AppColors.card,
              surfaceTintColor: Colors.transparent,
            )
          : null,
      bottomSheetTheme: brightness == Brightness.dark
          ? BottomSheetThemeData(
              backgroundColor: AppColors.card,
              surfaceTintColor: Colors.transparent,
            )
          : null,
      dividerTheme: DividerThemeData(color: AppColors.outlineVariant),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: _border(Colors.transparent),
        enabledBorder: _border(Colors.transparent),
        focusedBorder: _border(AppColors.herb, 1.5),
        errorBorder: _border(AppColors.error),
        focusedErrorBorder: _border(AppColors.error, 1.5),
        hintStyle: TextStyle(color: AppColors.outline),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.card,
        ),
        side: BorderSide(color: AppColors.outlineVariant, width: 1.5),
      ),
    );
    return base;
  }

  static OutlineInputBorder _border(Color c, [double w = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
}
