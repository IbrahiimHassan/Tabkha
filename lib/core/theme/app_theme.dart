import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Baladi Hearth" design tokens (from the Stitch design system).
class AppColors {
  AppColors._();
  static const primary = Color(0xFF005235);
  static const herb = Color(0xFF1F6B4A);
  static const saffron = Color(0xFFF4A62A);
  static const saffronContainer = Color(0xFFFEAE32);
  static const background = Color(0xFFEFFDF3);
  static const surfaceLow = Color(0xFFE9F7ED);
  static const surface = Color(0xFFE3F1E8);
  static const onSurface = Color(0xFF121E18);
  static const onSurfaceVariant = Color(0xFF3F4942);
  static const outline = Color(0xFF6F7972);
  static const outlineVariant = Color(0xFFBFC9C0);
  static const mint = Color(0xFFA8F3C8);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);
}

class AppTheme {
  AppTheme._();

  /// [useGoogleFonts] is false in tests (no network font fetching).
  static ThemeData light({bool useGoogleFonts = true}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.herb,
      primary: AppColors.primary,
      secondary: AppColors.saffronContainer,
      error: AppColors.error,
      surface: AppColors.background,
    );
    // Poppins for Latin, Cairo for Arabic (design system typography).
    final poppins = useGoogleFonts ? GoogleFonts.poppins().fontFamily : null;
    final cairo = useGoogleFonts ? GoogleFonts.cairo().fontFamily : null;
    final plain = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: poppins,
      fontFamilyFallback: cairo == null ? null : [cairo],
    );
    final base = plain.copyWith(
      textTheme: plain.textTheme.apply(bodyColor: AppColors.onSurface, displayColor: AppColors.onSurface),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: _border(Colors.transparent),
        enabledBorder: _border(Colors.transparent),
        focusedBorder: _border(AppColors.herb, 1.5),
        errorBorder: _border(AppColors.error),
        focusedErrorBorder: _border(AppColors.error, 1.5),
        hintStyle: const TextStyle(color: AppColors.outline),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.primary : Colors.white),
        side: const BorderSide(color: AppColors.outlineVariant, width: 1.5),
      ),
    );
    return base;
  }

  static OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
}
