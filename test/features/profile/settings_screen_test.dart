import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/theme/app_theme.dart';

import '../../support/test_app.dart';

Future<TestApp> _openSettings(WidgetTester tester,
    {String email = 'cook@tabkha.test', Map<String, Object> prefs = const {}}) async {
  final app = await pumpTabkha(tester, storedPrefs: prefs);
  await loginAs(tester, email);
  // Customer Home (AL-4) reaches Settings through Profile.
  if (find.byKey(const Key('open-settings')).evaluate().isEmpty) {
    await tester.tap(profileTab());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-settings')));
  } else {
    await tester.tap(find.byKey(const Key('open-settings')));
  }
  await tester.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('shows language, appearance, about and logout', (tester) async {
    await _openSettings(tester);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsWidgets);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('Large text mode'), findsOneWidget);
    expect(find.text('Terms and Privacy Policy'), findsOneWidget);
    expect(find.text('About Tabkha'), findsOneWidget);
    expect(find.text('v1.0'), findsOneWidget);
    expect(find.byKey(const Key('settings-logout')), findsOneWidget);
  });

  group('language', () {
    testWidgets('switching to Arabic localizes the screen, flips to RTL and is saved', (tester) async {
      final app = await _openSettings(tester);
      await tester.tap(find.byKey(const Key('lang-ar')));
      await tester.pumpAndSettle();

      expect(find.text('الإعدادات'), findsOneWidget);
      expect(Directionality.of(tester.element(find.text('الإعدادات'))), TextDirection.rtl);
      expect(app.settings.languageCode, 'ar');
      expect(app.prefs.getString(SettingsController.languageKey), 'ar');
    });

    testWidgets('the choice is stored on the cook profile (users.language)', (tester) async {
      final app = await _openSettings(tester);
      await tester.tap(find.byKey(const Key('lang-ar')));
      await tester.pumpAndSettle();
      expect((await app.users.get('cook_verified'))!.language, 'ar');
    });

    testWidgets('switching back to English restores the English screen', (tester) async {
      await _openSettings(tester);
      await tester.tap(find.byKey(const Key('lang-ar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lang-en')));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('a saved language is applied on the next launch', (tester) async {
      await pumpTabkha(tester, storedPrefs: {SettingsController.languageKey: 'ar'});
      expect(find.text('تسجيل الدخول'), findsWidgets); // login screen in Arabic
      expect(find.text('User Login'), findsNothing);
    });
  });

  group('large text', () {
    double scaleOf(WidgetTester tester) =>
        MediaQuery.of(tester.element(find.byType(Scaffold).first)).textScaler.scale(10) / 10;

    testWidgets('toggle enlarges text app-wide and is saved', (tester) async {
      final app = await _openSettings(tester);
      expect(scaleOf(tester), 1.0);

      await tester.tap(find.byKey(const Key('large-text-switch')));
      await tester.pumpAndSettle();

      expect(scaleOf(tester), 1.3);
      expect(app.settings.isLarge, isTrue);
      expect(app.prefs.getBool(SettingsController.largeTextKey), isTrue);
    });

    testWidgets('turning it off restores the normal size', (tester) async {
      await _openSettings(tester, prefs: {SettingsController.largeTextKey: true});
      expect(scaleOf(tester), 1.3);
      await tester.tap(find.byKey(const Key('large-text-switch')));
      await tester.pumpAndSettle();
      expect(scaleOf(tester), 1.0);
    });

    testWidgets('settings stay usable at large text (no overflow)', (tester) async {
      await _openSettings(tester, prefs: {SettingsController.largeTextKey: true});
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('settings-logout')), findsOneWidget);
    });

    testWidgets('the setting is shared through the provider', (tester) async {
      final app = await _openSettings(tester);
      final fromTree = Provider.of<SettingsController>(tester.element(find.text('Settings')), listen: false);
      expect(identical(fromTree, app.settings), isTrue);
    });
  });

  group('dark mode', () {
    tearDown(() => AppColors.dark = false);

    Brightness brightnessOf(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

    testWidgets('is an option under Appearance and starts off', (tester) async {
      await _openSettings(tester);
      expect(find.byKey(const Key('dark-mode-switch')), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('dark-mode-switch'))).value, isFalse);
      expect(brightnessOf(tester), Brightness.light);
      expect(AppColors.dark, isFalse);
    });

    testWidgets('turning it on switches the whole app to the dark theme and is saved', (tester) async {
      final app = await _openSettings(tester);
      final lightBackground = AppColors.background;
      await tester.tap(find.byKey(const Key('dark-mode-switch')));
      await tester.pumpAndSettle();

      expect(app.settings.isDark, isTrue);
      expect(app.prefs.getBool(SettingsController.darkModeKey), isTrue);
      expect(AppColors.dark, isTrue);
      expect(brightnessOf(tester), Brightness.dark);
      expect(AppColors.background, isNot(lightBackground));
      expect(Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor, AppColors.background);
      // Still on the Settings page, which is now dark too.
      expect(find.text('Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a saved dark choice is applied on start, and can be turned off', (tester) async {
      await _openSettings(tester, prefs: {SettingsController.darkModeKey: true});
      expect(brightnessOf(tester), Brightness.dark);
      await tester.tap(find.byKey(const Key('dark-mode-switch')));
      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.light);
      expect(AppColors.dark, isFalse);
    });

    for (final email in ['sara@tabkha.test', 'cook@tabkha.test']) {
      testWidgets('the $email home screen builds in dark mode without errors', (tester) async {
        await pumpTabkha(tester, storedPrefs: {SettingsController.darkModeKey: true});
        await loginAs(tester, email);
        expect(tester.takeException(), isNull);
        expect(brightnessOf(tester), Brightness.dark);
      });
    }
  });

  group('account options', () {
    testWidgets('log out asks for confirmation; cancel keeps the session', (tester) async {
      await _openSettings(tester);
      await tester.tap(find.byKey(const Key('settings-logout')));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('logout-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsNothing);
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('confirming log out returns to the login screen', (tester) async {
      await _openSettings(tester);
      await tester.tap(find.byKey(const Key('settings-logout')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('User Login'), findsOneWidget);
    });

    testWidgets('terms and about open an information dialog', (tester) async {
      await _openSettings(tester);
      await tester.tap(find.text('About Tabkha'));
      await tester.pumpAndSettle();
      expect(find.textContaining('connects verified home cooks'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.textContaining('connects verified home cooks'), findsNothing);
    });
  });

  group('every role can reach settings', () {
    for (final email in ['sara@tabkha.test', 'cook@tabkha.test', 'admin@tabkha.test']) {
      testWidgets(email, (tester) async {
        await _openSettings(tester, email: email);
        expect(find.text('Settings'), findsOneWidget);
      });
    }
  });
}
