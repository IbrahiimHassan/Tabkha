import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabkha/core/settings/settings_controller.dart';

Future<SharedPreferences> _prefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  test('defaults: follows the device language, normal text size', () async {
    final s = SettingsController(await _prefs());
    expect(s.locale, isNull);
    expect(s.languageCode, isNull);
    expect(s.isLarge, isFalse);
    expect(s.factor, 1.0);
  });

  test('works without storage (in-memory only)', () async {
    final s = SettingsController();
    await s.setLanguage('ar');
    s.setLarge(true);
    expect(s.locale, const Locale('ar'));
    expect(s.isLarge, isTrue);
  });

  test('language is persisted and restored by a new controller', () async {
    final prefs = await _prefs();
    await SettingsController(prefs).setLanguage('ar');
    expect(SettingsController(prefs).locale, const Locale('ar'));
  });

  test('large text is persisted and restored by a new controller', () async {
    final prefs = await _prefs();
    SettingsController(prefs).setLarge(true);
    final restored = SettingsController(prefs);
    expect(restored.isLarge, isTrue);
    expect(restored.factor, 1.3);
  });

  test('an unsupported stored language is ignored', () async {
    final s = SettingsController(await _prefs({SettingsController.languageKey: 'fr'}));
    expect(s.locale, isNull);
  });

  test('notifies listeners only when something changes', () async {
    final s = SettingsController(await _prefs());
    var calls = 0;
    s.addListener(() => calls++);
    await s.setLanguage('en');
    await s.setLanguage('en'); // no change
    s.setLarge(true);
    s.setLarge(true); // no change
    expect(calls, 2);
  });
}
