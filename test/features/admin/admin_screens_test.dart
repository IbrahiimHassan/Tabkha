import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/dishes/dish_repository.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/core/promo_codes/promo_code_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/users/user_repository.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/core/vendors/vendor_repository.dart';
import 'package:tabkha/features/admin/id_photo_source.dart';
import 'package:tabkha/features/admin/screens/admin_promo_codes_screen.dart';
import 'package:tabkha/features/admin/screens/admin_queue_screen.dart';
import 'package:tabkha/features/admin/screens/admin_shell.dart';
import 'package:tabkha/features/admin/screens/admin_vendors_screen.dart';
import 'package:tabkha/features/admin/screens/application_review_screen.dart';
import 'package:tabkha/features/admin/verification_writer.dart';

import '../../support/recording_verification_writer.dart';
import '../../support/test_app.dart' show kTestPhoto;

// Seed: pending Hanan Homemade (cook_pending, 1 dish), verified Umm Karim,
// rejected Mona's Table, suspended Salwa (not on any tab).

Vendor _pending(
  String uid,
  String name, {
  String? idPhotoPath,
  bool pledge = false,
  List<String> photos = const [],
}) => Vendor(
  uid: uid,
  kitchenName: name,
  bio: 'Bio of $name',
  address: 'Heliopolis, Cairo',
  geo: const GeoData(lat: 30.09, lng: 31.32, geohash: 'stq9k'),
  idPhotoPath: idPhotoPath,
  hygienePledge: pledge,
  kitchenPhotoUrls: photos,
);

class _Harness {
  _Harness(this.vendors, this.writer, this.photos);
  final MockVendorRepository vendors;
  final RecordingVerificationWriter writer;
  final MemoryIdPhotoSource photos;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  Future<void> Function(MockVendorRepository)? seed,
  String initial = '/admin/queue',
  String language = 'en',
  double scale = 1,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 2, 1800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final vendors = MockVendorRepository();
  await seed?.call(vendors);
  final writer = RecordingVerificationWriter(vendors);
  final photos = MemoryIdPhotoSource({
    'vendors/with_id/private/id.jpg': kTestPhoto,
  });

  final router = GoRouter(
    initialLocation: initial,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.adminQueue,
                name: AppRoutes.adminQueue,
                builder: (_, _) => const AdminQueueScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.adminVendors,
                name: AppRoutes.adminVendors,
                builder: (_, _) => const AdminVendorsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.adminPromoCodes,
                name: AppRoutes.adminPromoCodes,
                builder: (_, _) => const AdminPromoCodesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppPaths.adminApplicationReview,
        name: AppRoutes.adminApplicationReview,
        builder: (_, s) =>
            ApplicationReviewScreen(vendorId: s.pathParameters['vendorId']!),
      ),
      GoRoute(
        path: AppPaths.profile,
        name: AppRoutes.profile,
        builder: (_, _) => const Scaffold(body: Text('Profile destination')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<VendorRepository>.value(value: vendors),
        Provider<UserRepository>.value(value: MockUserRepository()),
        Provider<DishRepository>.value(value: MockDishRepository()),
        Provider<VerificationWriter>.value(value: writer),
        Provider<IdPhotoSource>.value(value: photos),
        Provider<PromoCodeRepository>.value(value: MockPromoCodeRepository()),
        Provider<VendorStatsRepository>.value(
          value: MockVendorStatsRepository(),
        ),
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
  return _Harness(vendors, writer, photos);
}

Finder _card(String uid) => find.byKey(ValueKey('admin-app-$uid'));

String _count(WidgetTester tester, String tab) {
  final texts = tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(Key('admin-tab-$tab')),
      matching: find.byType(Text),
    ),
  );
  return texts.last.data!;
}

Future<void> _openTab(WidgetTester tester, String tab) async {
  await tester.ensureVisible(find.byKey(Key('admin-tab-$tab')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('admin-tab-$tab')));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _openReview(WidgetTester tester, String uid) async {
  await tester.ensureVisible(_card(uid));
  await tester.pumpAndSettle();
  await tester.tap(_card(uid));
  await tester.pumpAndSettle();
  expect(find.byType(ApplicationReviewScreen), findsOneWidget);
}

void main() {
  group('Admin queue', () {
    testWidgets('tabs show counts; each tab lists its applications', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Tabkha Admin'), findsOneWidget);
      expect(
        find.text('Applications'),
        findsNWidgets(2),
        reason: 'heading and bottom-nav label',
      );
      expect(_count(tester, 'pending'), '1');
      expect(_count(tester, 'approved'), '1');
      expect(_count(tester, 'rejected'), '1');

      expect(_card(SeedData.pendingCookId), findsOneWidget);
      expect(find.text('Hanan Homemade'), findsOneWidget);
      expect(find.text('Hanan Said'), findsOneWidget);
      expect(find.text('Nasr City, Cairo'), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('1 dish • No ID photo'), findsOneWidget);

      await _openTab(tester, 'approved');
      expect(_card(SeedData.verifiedCookId), findsOneWidget);
      expect(_card(SeedData.pendingCookId), findsNothing);
      await _openTab(tester, 'rejected');
      expect(_card(SeedData.rejectedCookId), findsOneWidget);
      expect(_card(SeedData.suspendedCookId), findsNothing);
    });

    testWidgets(
      'pending is sorted by kitchen name; search covers kitchen and applicant',
      (tester) async {
        await _pump(
          tester,
          seed: (v) async {
            await v.create(_pending('zed', 'Zed Kitchen'));
            await v.create(_pending('abla', "Abla Mona's Casseroles"));
          },
        );
        expect(_count(tester, 'pending'), '3');
        final tops = [
          'abla',
          SeedData.pendingCookId,
          'zed',
        ].map((id) => tester.getTopLeft(_card(id)).dy).toList();
        expect(tops[0], lessThan(tops[1]));
        expect(tops[1], lessThan(tops[2]));
        expect(find.text('Unknown applicant'), findsNWidgets(2));

        await tester.enterText(find.byKey(const Key('admin-search')), 'said');
        await tester.pumpAndSettle();
        expect(_card(SeedData.pendingCookId), findsOneWidget);
        expect(_card('zed'), findsNothing);
        expect(
          _count(tester, 'pending'),
          '3',
          reason: 'counts are not filtered',
        );

        await tester.enterText(
          find.byKey(const Key('admin-search')),
          'casserole',
        );
        await tester.pumpAndSettle();
        expect(_card('abla'), findsOneWidget);

        await tester.enterText(find.byKey(const Key('admin-search')), 'pizza');
        await tester.pumpAndSettle();
        expect(find.text('No applications match “pizza”'), findsOneWidget);
      },
    );

    testWidgets('empty pending tab, with a shortcut to approved kitchens', (
      tester,
    ) async {
      await _pump(
        tester,
        seed: (v) => v.setVerification(
          SeedData.pendingCookId,
          VerificationStatus.verified,
        ),
      );
      expect(find.byKey(const Key('admin-empty-pending')), findsOneWidget);
      expect(find.text('No pending applications'), findsOneWidget);
      expect(_count(tester, 'pending'), '0');
      await tester.tap(find.byKey(const Key('admin-view-approved')));
      await tester.pumpAndSettle();
      expect(_card(SeedData.pendingCookId), findsOneWidget);
      expect(_card(SeedData.verifiedCookId), findsOneWidget);
    });

    testWidgets(
      'bottom nav switches between Applications, Vendors and Promo codes',
      (tester) async {
        await _pump(tester);
        await tester.tap(find.byKey(const Key('admin-nav-vendors')));
        await tester.pumpAndSettle();
        expect(find.byType(AdminVendorsScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin-nav-promo')));
        await tester.pumpAndSettle();
        expect(find.byType(AdminPromoCodesScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin-nav-applications')));
        await tester.pumpAndSettle();
        expect(_card(SeedData.pendingCookId), findsOneWidget);
      },
    );
  });

  group('Application review', () {
    testWidgets('shows applicant, kitchen, ID placeholder, photos and pledge', (
      tester,
    ) async {
      await _pump(tester);
      await _openReview(tester, SeedData.pendingCookId);
      expect(find.text('Application review'), findsOneWidget);
      expect(find.text('Hanan Said'), findsOneWidget);
      expect(find.text('+201000000002'), findsOneWidget);
      expect(find.text('Nasr City, Cairo'), findsOneWidget);
      expect(find.text('Pastries and stuffed vegetables.'), findsOneWidget);
      await _scrollTo(tester, find.byKey(const Key('admin-pledge-missing')));
      expect(find.byKey(const Key('admin-id-none')), findsOneWidget);
      expect(find.text('No kitchen photos uploaded'), findsOneWidget);
    });

    testWidgets(
      'ID is blurred until tapped; an unloadable ID shows a placeholder',
      (tester) async {
        final h = await _pump(
          tester,
          seed: (v) async {
            await v.create(
              _pending(
                'with_id',
                'Aa Kitchen',
                idPhotoPath: 'vendors/with_id/private/id.jpg',
                pledge: true,
                photos: ['mock://k0.jpg', 'mock://k1.jpg'],
              ),
            );
            await v.create(
              _pending(
                'broken_id',
                'Ab Kitchen',
                idPhotoPath: 'vendors/broken_id/private/id.jpg',
              ),
            );
          },
        );
        await _openReview(tester, 'with_id');
        await _scrollTo(tester, find.byKey(const Key('admin-id-reveal')));
        expect(h.photos.requested, ['vendors/with_id/private/id.jpg']);
        expect(find.byKey(const Key('admin-id-blurred')), findsOneWidget);
        expect(find.text('Tap to reveal the ID photo'), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin-id-reveal')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('admin-id-blurred')), findsNothing);
        expect(find.byKey(const Key('admin-id-image')), findsOneWidget);
        await _scrollTo(tester, find.byKey(const Key('admin-pledge-signed')));
        expect(find.text('Kitchen photos (2)'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await _openReview(tester, 'broken_id');
        await _scrollTo(tester, find.byKey(const Key('admin-id-unavailable')));
        expect(find.text('ID photo unavailable'), findsOneWidget);
        expect(find.byKey(const Key('admin-review-error')), findsNothing);
      },
    );

    testWidgets('the reason box has a Done key that closes the keyboard', (tester) async {
      await _pump(tester);
      await _openReview(tester, SeedData.pendingCookId);
      await _scrollTo(tester, find.byKey(const Key('admin-reason')));
      await tester.tap(find.byKey(const Key('admin-reason')));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      final field = tester.widget<TextField>(find.byKey(const Key('admin-reason')));
      expect(field.textInputAction, TextInputAction.done);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets(
      'reject needs a reason and a confirmation; writes once and returns to the queue',
      (tester) async {
        final h = await _pump(tester);
        await _openReview(tester, SeedData.pendingCookId);
        ButtonStyleButton reject() => tester.widget<ButtonStyleButton>(
          find.byKey(const Key('admin-reject')),
        );
        expect(reject().onPressed, isNull);

        await _scrollTo(tester, find.byKey(const Key('admin-reason')));
        await tester.enterText(find.byKey(const Key('admin-reason')), '    ');
        await tester.pump();
        expect(
          reject().onPressed,
          isNull,
          reason: 'whitespace is not a reason',
        );

        await tester.enterText(
          find.byKey(const Key('admin-reason')),
          'The ID photo is blurry.',
        );
        await tester.pump();
        expect(reject().onPressed, isNotNull);

        await tester.tap(find.byKey(const Key('admin-reject')));
        await tester.pumpAndSettle();
        expect(find.text('Reject Hanan Homemade?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin-confirm-cancel')));
        await tester.pumpAndSettle();
        expect(h.writer.calls, isEmpty, reason: 'cancel writes nothing');

        await tester.tap(find.byKey(const Key('admin-reject')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('admin-confirm')));
        await tester.pumpAndSettle();

        expect(h.writer.calls, [
          ('reject', SeedData.pendingCookId, 'The ID photo is blurry.'),
        ]);
        expect(find.byType(ApplicationReviewScreen), findsNothing);
        expect(find.byType(AdminQueueScreen), findsOneWidget);
        expect(find.text('Hanan Homemade rejected'), findsOneWidget);
        expect(_count(tester, 'pending'), '0');
        expect(_count(tester, 'rejected'), '2');
        final v = (await h.vendors.get(SeedData.pendingCookId))!;
        expect(v.verificationStatus, VerificationStatus.rejected);
        expect(v.rejectionReason, 'The ID photo is blurry.');
      },
    );

    testWidgets('approve asks for confirmation and writes only the decision', (
      tester,
    ) async {
      final h = await _pump(tester);
      await _openReview(tester, SeedData.pendingCookId);
      await tester.tap(find.byKey(const Key('admin-approve')));
      await tester.pumpAndSettle();
      expect(find.text('Approve Hanan Homemade?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('admin-confirm')));
      await tester.pumpAndSettle();

      expect(h.writer.calls, [('approve', SeedData.pendingCookId, null)]);
      expect(find.text('Hanan Homemade approved'), findsOneWidget);
      expect(_count(tester, 'approved'), '2');
      expect(find.byKey(const Key('admin-empty-pending')), findsOneWidget);
      expect(
        (await h.vendors.get(SeedData.pendingCookId))!.verificationStatus,
        VerificationStatus.verified,
      );
    });

    testWidgets('a failed write keeps the admin on the review with a message', (
      tester,
    ) async {
      final h = await _pump(tester);
      h.writer.fail = true;
      await _openReview(tester, SeedData.pendingCookId);
      await tester.tap(find.byKey(const Key('admin-approve')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't save the decision. Please try again."),
        findsOneWidget,
      );
      expect(find.byType(ApplicationReviewScreen), findsOneWidget);
      expect(
        (await h.vendors.get(SeedData.pendingCookId))!.verificationStatus,
        VerificationStatus.pending,
      );
    });

    testWidgets(
      'a decided application opens read-only with its rejection reason',
      (tester) async {
        await _pump(tester);
        await _openTab(tester, 'rejected');
        await _openReview(tester, SeedData.rejectedCookId);
        await _scrollTo(
          tester,
          find.byKey(const Key('admin-rejection-reason')),
        );
        expect(find.textContaining('The ID photo is blurry'), findsOneWidget);
        expect(find.byKey(const Key('admin-approve')), findsNothing);
        expect(find.byKey(const Key('admin-reject')), findsNothing);
        expect(find.byKey(const Key('admin-reason')), findsNothing);
      },
    );

    testWidgets('an unknown vendor id shows "Application not found"', (
      tester,
    ) async {
      await _pump(tester, initial: '/admin/queue/nobody');
      expect(find.byKey(const Key('admin-review-not-found')), findsOneWidget);
    });
  });

  testWidgets(
    'Arabic, RTL, 1.3x text at 360px: queue and review lay out without overflow',
    (tester) async {
      await _pump(
        tester,
        language: 'ar',
        scale: 1.3,
        width: 360,
        seed: (v) => v.create(
          _pending(
            'with_id',
            'مطبخ طنط سلوى للأكلات البيتية',
            idPhotoPath: 'vendors/with_id/private/id.jpg',
            pledge: true,
            photos: ['mock://k0.jpg'],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('إدارة طبخة'), findsOneWidget);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('admin-queue-list'))),
        ),
        TextDirection.rtl,
      );
      for (final tab in ['approved', 'rejected', 'pending']) {
        await _openTab(tester, tab);
        expect(tester.takeException(), isNull);
      }
      await _openReview(tester, 'with_id');
      await _scrollTo(tester, find.byKey(const Key('admin-reason')));
      await tester.enterText(
        find.byKey(const Key('admin-reason')),
        'صورة الهوية غير واضحة. يُرجى رفع صورة واضحة.',
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
