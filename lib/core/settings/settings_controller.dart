import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/text_scale_controller.dart';

/// App-wide display settings (language + large text), persisted in
/// SharedPreferences. A null locale means "follow the device language".
class SettingsController extends TextScaleController {
  SettingsController([SharedPreferences? prefs]) : _prefs = prefs {
    final lang = prefs?.getString(languageKey);
    if (lang == 'ar' || lang == 'en') _locale = Locale(lang!);
    super.setLarge(prefs?.getBool(largeTextKey) ?? false);
  }

  static const languageKey = 'settings.language';
  static const largeTextKey = 'settings.largeText';

  final SharedPreferences? _prefs;
  Locale? _locale;

  Locale? get locale => _locale;

  /// 'ar' or 'en'; the effective language when following the device is null.
  String? get languageCode => _locale?.languageCode;

  Future<void> setLanguage(String code) async {
    assert(code == 'ar' || code == 'en');
    if (_locale?.languageCode == code) return;
    _locale = Locale(code);
    notifyListeners();
    await _prefs?.setString(languageKey, code);
  }

  @override
  void setLarge(bool value) {
    super.setLarge(value);
    _prefs?.setBool(largeTextKey, value);
  }
}
