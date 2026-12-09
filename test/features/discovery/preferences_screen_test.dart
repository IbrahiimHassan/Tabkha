import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/preferences/mock_preferences_repository.dart';
import 'package:tabkha/core/preferences/preferences_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/discovery/screens/preferences_screen.dart';

// Seed for Sara (cust_1): diet 'vegetarian' (old single field), avoid nuts,
// budget up to 120, 10 km. Omar (cust_2) has nothing saved.

class _FlakyPrefs implements PreferencesRepository {
  final inner = MockPreferencesRepository();
  bool failGet = false;
  bool failSave = false;
  @override
  Future<Preferences?> get(String uid) async {
    if (failGet) throw StateError('offline');
    return inner.get(uid);
  }

  @override
  Stream<Preferences?> watch(String uid) => inner.watch(uid);
  @override
  Future<void> save(Preferences prefs) async {
    if (failSave) throw StateError('offline');
    await inner.save(prefs);
  }
}

/// Opened from a page that records what Preferences pops with.
Future<_FlakyPrefs> _pump(
  WidgetTester tester, {
  String email = 'sara@tabkha.test',
  _FlakyPrefs? repo,
  String language = 'en',
  double scale = 1,
  double width = 390,
  List<Object?>? popped,
}) async {
  tester.view.physicalSize = Size(width * 2, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final authRepo = MockAuthRepository(seeded: true);
  await authRepo.signIn(email, 'password123');
  final auth = AuthController(
    authRepo,
    MockUserRepository(),
    MockVendorRepository(),
  );
  addTearDown(auth.dispose);
  while (!auth.session.isSignedIn) {
    await tester.pump();
  }
  final prefs = repo ?? _FlakyPrefs();
  final router = GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(
        path: '/start',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final result = await context.pushNamed<bool>(
                  AppRoutes.preferences,
                );
                popped?.add(result);
              },
              child: const Text('Open preferences'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppPaths.preferences,
        name: AppRoutes.preferences,
        builder: (_, _) => const PreferencesScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<PreferencesRepository>.value(value: prefs),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(useGoogleFonts: false),
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open preferences'));
  await tester.pumpAndSettle();
  return prefs;
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

bool _selected(WidgetTester tester, String key) =>
    tester.widget<FilterChip>(find.byKey(ValueKey(key))).selected;

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('PreferencesScreen', () {
    testWidgets(
      'loads saved preferences; the old single diet becomes an "I prefer" tag',
      (tester) async {
        await _pump(tester);
        expect(find.text('Dietary Preferences'), findsOneWidget);
        expect(_selected(tester, 'prefs-tag-vegetarian'), isTrue);
        expect(_selected(tester, 'prefs-tag-spicy'), isFalse);
        expect(find.text('1 selected'), findsOneWidget);
        expect(_selected(tester, 'prefs-allergen-nuts'), isTrue);
        expect(find.text('1 flagged'), findsOneWidget);
        expect(find.text('Up to 120 EGP'), findsOneWidget);
        await _scrollTo(tester, find.byKey(const Key('prefs-distance-slider')));
        expect(find.text('10 km'), findsOneWidget);
      },
    );

    testWidgets('a customer with nothing saved starts from defaults', (
      tester,
    ) async {
      await _pump(tester, email: 'omar@tabkha.test');
      expect(find.text('None selected'), findsOneWidget);
      expect(find.text('Any price'), findsOneWidget);
      await _scrollTo(tester, find.byKey(const Key('prefs-distance-slider')));
      expect(find.text('10 km'), findsOneWidget);
    });

    testWidgets(
      'save writes every field, clears the old diet, and pops with true',
      (tester) async {
        final popped = <Object?>[];
        final repo = await _pump(tester, popped: popped);
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('prefs-tag-spicy')),
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('prefs-tag-healthy')),
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('prefs-allergen-dairy')),
        );
        expect(find.text('3 selected'), findsOneWidget);
        expect(find.text('2 flagged'), findsOneWidget);

        await _scrollTo(tester, find.byKey(const Key('prefs-distance-slider')));
        await tester.drag(
          find.byKey(const Key('prefs-distance-slider')),
          const Offset(-2000, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 km'), findsWidgets);

        await tester.tap(find.byKey(const Key('prefs-save')));
        await tester.pumpAndSettle();
        expect(find.text('Preferences saved'), findsOneWidget);
        expect(find.text('Open preferences'), findsOneWidget);
        expect(popped, [true]);

        final saved = (await repo.inner.get(SeedData.customer1Id))!;
        expect(saved.diet, isNull);
        expect(saved.preferredTags, ['healthy', 'spicy', 'vegetarian']);
        expect(saved.avoidAllergens, ['dairy', 'nuts']);
        expect(saved.budgetMin, isNull);
        expect(saved.budget, 120);
        expect(saved.maxDistance, 1);
      },
    );

    testWidgets('budget range slider sets both ends; the ends mean no limit', (
      tester,
    ) async {
      final repo = await _pump(tester, email: 'omar@tabkha.test');
      final slider = find.byKey(const Key('prefs-budget-slider'));
      await _scrollTo(tester, slider);
      final box = tester.getRect(slider);
      // Drag the low thumb a quarter of the way in, the high thumb a quarter back.
      await tester.dragFrom(
        Offset(box.left + 24, box.center.dy),
        Offset(box.width / 4, 0),
      );
      await tester.pumpAndSettle();
      await tester.dragFrom(
        Offset(box.right - 24, box.center.dy),
        Offset(-box.width / 4, 0),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(' to '), findsOneWidget);
      await tester.tap(find.byKey(const Key('prefs-save')));
      await tester.pumpAndSettle();
      final saved = (await repo.inner.get(SeedData.customer2Id))!;
      expect(saved.budgetMin, isNotNull);
      expect(saved.budget, isNotNull);
      expect(saved.budgetMin!, lessThan(saved.budget!));
      expect(saved.budgetMin! % 10, 0, reason: 'steps of 10 EGP');
    });

    testWidgets('a failed save keeps the screen open with a message', (
      tester,
    ) async {
      final repo = _FlakyPrefs()..failSave = true;
      final popped = <Object?>[];
      await _pump(tester, repo: repo, popped: popped);
      await tester.tap(find.byKey(const Key('prefs-save')));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't save your preferences. Please try again."),
        findsOneWidget,
      );
      expect(find.text('Dietary Preferences'), findsOneWidget);
      expect(popped, isEmpty);
    });

    testWidgets('a failed load shows retry, which recovers', (tester) async {
      final repo = _FlakyPrefs()..failGet = true;
      await _pump(tester, repo: repo);
      expect(find.byKey(const Key('prefs-error')), findsOneWidget);
      expect(find.byKey(const Key('prefs-save')), findsNothing);
      repo.failGet = false;
      await tester.tap(find.byKey(const Key('prefs-retry')));
      await tester.pumpAndSettle();
      expect(find.text('1 flagged'), findsOneWidget);
    });

    testWidgets('Arabic, RTL, 1.3x text at 360px: no overflow', (tester) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(find.text('التفضيلات الغذائية'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(const Key('prefs-list')))),
        TextDirection.rtl,
      );
      await _scrollTo(tester, find.byKey(const Key('prefs-distance-slider')));
      expect(tester.takeException(), isNull);
    });
  });
}
