import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/features/vendor_onboarding/onboarding_controller.dart';
import 'package:tabkha/features/vendor_onboarding/photo_picker.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/vendor_onboarding/onboarding_storage.dart';
import 'package:tabkha/services/location/geocoding_service.dart';

import '../../support/test_app.dart';

const _email = 'newcook@tabkha.test';
const _uid = 'uid_1';

/// A cook who just registered: a profile, but no kitchen yet.
Future<TestApp> _newCook(WidgetTester tester, {GeocodingService? geocoder}) async {
  final app = await pumpTabkha(tester, geocoder: geocoder);
  await app.auth.registerWithEmail(_email, 'password123');
  await app.auth.signOut();
  await app.users.create(const AppUser(uid: _uid, role: UserRole.cook, name: 'New Cook', phone: '+201000000099'));
  await loginAs(tester, _email);
  return app;
}

Future<void> _fillStep1(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('kitchen-name')), "Umm Ali's Kitchen");
}

/// Drops a pin by tapping the middle of the map, then waits for the address.
Future<void> _pinOnMap(WidgetTester tester) async {
  await tester.tapAt(tester.getCenter(find.byKey(const Key('onboarding-map'))));
  await tester.pump(const Duration(seconds: 1)); // flutter_map waits out a possible double tap
  await tester.pumpAndSettle();
}

Future<void> _tapNext(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('onboarding-next')));
  await tester.tap(find.byKey(const Key('onboarding-next')));
  await tester.pumpAndSettle();
}

Future<void> _addPhoto(WidgetTester tester, TestApp app, Key trigger, PhotoSource via) async {
  app.picker.queue.add(kTestPhoto);
  await tester.ensureVisible(find.byKey(trigger));
  await tester.tap(find.byKey(trigger));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(via == PhotoSource.camera ? 'source-camera' : 'source-gallery')));
  await tester.pumpAndSettle();
}

Future<void> _toMap(WidgetTester tester) async {
  await _fillStep1(tester);
  await _tapNext(tester);
}

Future<void> _toStep2(WidgetTester tester) async {
  await _toMap(tester);
  await _pinOnMap(tester);
  await _tapNext(tester);
}

Future<void> _toStep3(WidgetTester tester, TestApp app) async {
  await _toStep2(tester);
  await _addPhoto(tester, app, const Key('id-add'), PhotoSource.camera);
  await _tapNext(tester);
}

void main() {
  group('entry', () {
    testWidgets('a new cook lands on step 1 of 3', (tester) async {
      await _newCook(tester);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Your kitchen'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-back')), findsNothing);
    });

    testWidgets('a cook can reach settings (and log out) from onboarding', (tester) async {
      await _newCook(tester);
      await tester.tap(find.byKey(const Key('onboarding-settings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings-logout')), findsOneWidget);
    });
  });

  group('step 1: kitchen', () {
    testWidgets('requires a kitchen name', (tester) async {
      await _newCook(tester);
      await _tapNext(tester);
      expect(find.text('Enter your kitchen name'), findsOneWidget);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.byKey(const Key('kitchen-address')), findsNothing);
    });

    testWidgets('Next opens the map instead of asking for a typed address', (tester) async {
      await _newCook(tester);
      await _toMap(tester);
      expect(find.byKey(const Key('onboarding-map')), findsOneWidget);
      expect(find.text('Pin your kitchen'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });

    testWidgets('Next stays disabled until a pin is placed', (tester) async {
      await _newCook(tester);
      await _toMap(tester);
      final next = find.descendant(
        of: find.byKey(const Key('onboarding-next')),
        matching: find.byType(FilledButton),
      );
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      expect(find.byKey(const Key('onboarding-pin')), findsNothing);
    });

    testWidgets('a pin shows the address read from the map and moves to step 2', (tester) async {
      await _newCook(tester);
      await _toMap(tester);
      await _pinOnMap(tester);
      expect(find.byKey(const Key('onboarding-pin')), findsOneWidget);
      expect(find.text('12 Tahrir St, Cairo'), findsOneWidget);
      await _tapNext(tester);
      expect(find.text('Step 2 of 3'), findsOneWidget);
    });

    testWidgets('an address that cannot be found falls back to the coordinates', (tester) async {
      await _newCook(tester, geocoder: fakeGeocoder(body: '[]'));
      await _toMap(tester);
      await _pinOnMap(tester);
      expect(find.textContaining('Pinned location ('), findsOneWidget);
      await _tapNext(tester);
      expect(find.text('Step 2 of 3'), findsOneWidget);
    });

    testWidgets('an offline address lookup still lets the cook continue', (tester) async {
      await _newCook(tester, geocoder: fakeGeocoder(throws: true));
      await _toMap(tester);
      await _pinOnMap(tester);
      expect(find.textContaining('Pinned location ('), findsOneWidget);
      await _tapNext(tester);
      expect(find.text('Step 2 of 3'), findsOneWidget);
    });

    testWidgets('going back from the map keeps the kitchen name', (tester) async {
      await _newCook(tester);
      await _toMap(tester);
      await tester.tap(find.byKey(const Key('onboarding-back')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, "Umm Ali's Kitchen"), findsOneWidget);
    });

    testWidgets('going back from step 2 keeps the pin', (tester) async {
      await _newCook(tester);
      await _toStep2(tester);
      await tester.tap(find.byKey(const Key('onboarding-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('onboarding-pin')), findsOneWidget);
      expect(find.text('12 Tahrir St, Cairo'), findsOneWidget);
    });
  });

  group('step 2: ID photo', () {
    testWidgets('cannot continue without a photo', (tester) async {
      await _newCook(tester);
      await _toStep2(tester);
      await _tapNext(tester);
      expect(find.byKey(const Key('id-error')), findsOneWidget);
      expect(find.text('Step 2 of 3'), findsOneWidget);
    });

    testWidgets('a photo from the camera is previewed and can be removed', (tester) async {
      final app = await _newCook(tester);
      await _toStep2(tester);
      await _addPhoto(tester, app, const Key('id-add'), PhotoSource.camera);
      expect(app.picker.requested, [PhotoSource.camera]);
      expect(find.byKey(const Key('id-preview')), findsOneWidget);
      await tester.tap(find.byKey(const Key('id-remove')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('id-preview')), findsNothing);
      expect(find.byKey(const Key('id-add')), findsOneWidget);
    });

    testWidgets('the gallery works too, and says the photo stays private', (tester) async {
      final app = await _newCook(tester);
      await _toStep2(tester);
      await _addPhoto(tester, app, const Key('id-add'), PhotoSource.gallery);
      expect(app.picker.requested, [PhotoSource.gallery]);
      expect(find.text('Private: never shown to customers'), findsOneWidget);
    });

    testWidgets('cancelling the picker keeps the empty state', (tester) async {
      final app = await _newCook(tester);
      await _toStep2(tester);
      app.picker.queue.add(null);
      await tester.tap(find.byKey(const Key('id-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('source-camera')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('id-add')), findsOneWidget);
    });

    testWidgets('a camera error shows a message instead of crashing', (tester) async {
      final app = await _newCook(tester);
      await _toStep2(tester);
      app.picker.throws = true;
      await tester.tap(find.byKey(const Key('id-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('source-camera')));
      await tester.pumpAndSettle();
      expect(find.text("We couldn't open the photo. Please try again."), findsOneWidget);
    });
  });

  group('step 3: kitchen photos, pledge and submit', () {
    testWidgets('needs a kitchen photo and the pledge', (tester) async {
      final app = await _newCook(tester);
      await _toStep3(tester, app);
      expect(find.text('Step 3 of 3'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('onboarding-submit')));
      await tester.tap(find.byKey(const Key('onboarding-submit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kitchen-photos-error')), findsOneWidget);
      expect(find.byKey(const Key('pledge-error')), findsOneWidget);
      expect(app.storage.uploaded, isEmpty);
      expect(await app.vendors.get(_uid), isNull);
    });

    testWidgets('accepts at most five kitchen photos', (tester) async {
      final app = await _newCook(tester);
      await _toStep3(tester, app);
      for (var i = 0; i < 5; i++) {
        await _addPhoto(tester, app, const Key('kitchen-add'), PhotoSource.gallery);
      }
      expect(find.byKey(const Key('kitchen-photo-4')), findsOneWidget);
      expect(find.byKey(const Key('kitchen-add')), findsNothing);
    });

    testWidgets('a kitchen photo can be removed', (tester) async {
      final app = await _newCook(tester);
      await _toStep3(tester, app);
      await _addPhoto(tester, app, const Key('kitchen-add'), PhotoSource.gallery);
      await tester.tap(find.byKey(const Key('kitchen-remove-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kitchen-photo-0')), findsNothing);
    });

    testWidgets('submitting creates a pending, unverified vendor and moves to review', (tester) async {
      final app = await _newCook(tester);
      await _toStep3(tester, app);
      await _addPhoto(tester, app, const Key('kitchen-add'), PhotoSource.camera);
      await _addPhoto(tester, app, const Key('kitchen-add'), PhotoSource.gallery);
      await tester.ensureVisible(find.byKey(const Key('hygiene-pledge')));
      await tester.tap(find.byKey(const Key('hygiene-pledge')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('onboarding-submit')));
      await tester.tap(find.byKey(const Key('onboarding-submit')));
      await tester.pumpAndSettle();

      final v = (await app.vendors.get(_uid))!;
      expect(v.kitchenName, "Umm Ali's Kitchen");
      expect(v.address, '12 Tahrir St, Cairo');
      expect(v.verificationStatus, VerificationStatus.pending);
      expect(v.isVerified, isFalse);
      expect(v.rejectionReason, isNull);
      expect(v.hygienePledge, isTrue);
      expect(v.geo.lat, closeTo(30.0444, 1e-6));
      expect(v.geo.lng, closeTo(31.2357, 1e-6));
      expect(v.geo.geohash, isNotEmpty);
      expect(v.idPhotoPath, 'vendors/$_uid/private/id.jpg');
      expect(v.kitchenPhotoUrls, hasLength(2));
      expect(app.storage.uploaded, hasLength(3));
      expect(find.text('Under review'), findsWidgets); // guard moved the cook
    });

    testWidgets('a failed upload creates nothing and lets the cook retry', (tester) async {
      final app = await _newCook(tester);
      await _toStep3(tester, app);
      await _addPhoto(tester, app, const Key('kitchen-add'), PhotoSource.gallery);
      await tester.ensureVisible(find.byKey(const Key('hygiene-pledge')));
      await tester.tap(find.byKey(const Key('hygiene-pledge')));
      await tester.pumpAndSettle();
      app.storage.failing = true;
      await tester.ensureVisible(find.byKey(const Key('onboarding-submit')));
      await tester.tap(find.byKey(const Key('onboarding-submit')));
      await tester.pumpAndSettle();
      expect(find.text("We couldn't submit your application. Check your connection and try again."), findsOneWidget);
      expect(await app.vendors.get(_uid), isNull);

      app.storage.failing = false;
      await tester.tap(find.byKey(const Key('onboarding-submit')));
      await tester.pumpAndSettle();
      expect(await app.vendors.get(_uid), isNotNull);
    });
  });

  group('rejected cook resubmits', () {
    testWidgets('edit & resubmit is prefilled, needs fresh photos, then returns to review', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'rejected@tabkha.test');
      await tester.tap(find.byKey(const Key('edit-resubmit')));
      await tester.pumpAndSettle();

      final rejected = (await app.vendors.get('cook_rejected'))!;
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, rejected.kitchenName), findsOneWidget);
      await _tapNext(tester); // the map opens with the old pin already placed
      expect(find.byKey(const Key('onboarding-pin')), findsOneWidget);
      expect(find.text(rejected.address), findsOneWidget);
      await _tapNext(tester);
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.byKey(const Key('resubmit-note')), findsOneWidget);

      await _addPhoto(tester, app, const Key('id-add'), PhotoSource.camera);
      await _tapNext(tester);
      await _addPhoto(tester, app, const Key('kitchen-add'), PhotoSource.gallery);
      await tester.ensureVisible(find.byKey(const Key('hygiene-pledge')));
      await tester.tap(find.byKey(const Key('hygiene-pledge')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('onboarding-submit')));
      await tester.tap(find.byKey(const Key('onboarding-submit')));
      await tester.pumpAndSettle();

      final v = (await app.vendors.get('cook_rejected'))!;
      expect(v.verificationStatus, VerificationStatus.pending);
      expect(v.rejectionReason, isNull);
      expect(find.text('Your application is under review'), findsOneWidget);
    });

    testWidgets('a new cook sees no resubmission note', (tester) async {
      final app = await _newCook(tester);
      await _toStep2(tester);
      expect(find.byKey(const Key('resubmit-note')), findsNothing);
      expect(app.storage.uploaded, isEmpty);
    });
  });

  group('OnboardingController', () {
    OnboardingController make({MockVendorRepository? vendors, MockOnboardingStorage? storage}) =>
        OnboardingController(
          vendors: vendors ?? MockVendorRepository(),
          storage: storage ?? MockOnboardingStorage(),
          geocoder: fakeGeocoder(),
        )..setUser('u1');

    test('the draft is cleared when a different user signs in', () {
      final c = make();
      c.setKitchen(name: 'K', bio: '');
      c.setHygienePledge(true);
      c.setUser('u2');
      expect(c.kitchenName, isEmpty);
      expect(c.hygienePledge, isFalse);
    });

    test('a draft without a pin on the map cannot be submitted', () async {
      final c = make();
      c.setKitchen(name: 'K', bio: '');
      c.setIdPhoto(kTestPhoto);
      c.addKitchenPhoto(kTestPhoto);
      c.setHygienePledge(true);
      expect(c.pinned, isNull);
      expect(c.submit(), throwsA(isA<OnboardingException>()));
    });

    test('setLocation stores the pin and its address', () {
      final c = make();
      c.setKitchen(name: 'K', bio: '');
      c.setLocation(const GeoPoint2(30.05, 31.24), '  12 Tahrir St  ');
      expect(c.pinned!.lat, 30.05);
      expect(c.pinned!.lng, 31.24);
      expect(c.address, '12 Tahrir St');
      expect(c.step1Valid, isTrue);
    });

    test('addressFor reads the address of a pin, or null when it cannot', () async {
      final c = make();
      expect(await c.addressFor(const GeoPoint2(30, 31)), '12 Tahrir St, Cairo');
      final offline = OnboardingController(
        vendors: MockVendorRepository(),
        storage: MockOnboardingStorage(),
        geocoder: fakeGeocoder(throws: true),
      );
      expect(await offline.addressFor(const GeoPoint2(30, 31)), isNull);
    });

    test('submit refuses incomplete drafts without touching storage or the database', () async {
      final storage = MockOnboardingStorage();
      final vendors = MockVendorRepository();
      final c = make(vendors: vendors, storage: storage);
      expect(c.submit(), throwsA(isA<OnboardingException>()));
      expect(storage.uploaded, isEmpty);
      expect(await vendors.get('u1'), isNull);
    });

    test('a cook whose application is pending or approved cannot submit again', () async {
      for (final uid in ['cook_pending', 'cook_verified', 'cook_suspended']) {
        final vendors = MockVendorRepository();
        final before = await vendors.get(uid);
        final c = OnboardingController(vendors: vendors, storage: MockOnboardingStorage(), geocoder: fakeGeocoder())
          ..setUser(uid);
        c.setKitchen(name: 'K', bio: '');
        c.setLocation(const GeoPoint2(30.0, 31.0), 'A');
        c.setIdPhoto(kTestPhoto);
        c.addKitchenPhoto(kTestPhoto);
        c.setHygienePledge(true);
        await expectLater(
          c.submit(),
          throwsA(isA<OnboardingException>().having((e) => e.key, 'key', 'alreadySubmitted')),
        );
        expect((await vendors.get(uid))!.kitchenName, before!.kitchenName);
      }
    });

    test('a rejected cook can resubmit: details updated, back to pending, reason cleared', () async {
      final vendors = MockVendorRepository();
      final storage = MockOnboardingStorage();
      final c = OnboardingController(vendors: vendors, storage: storage, geocoder: fakeGeocoder())
        ..setUser('cook_rejected');
      c.prefillFrom(await vendors.get('cook_rejected'));
      expect(c.isResubmission, isTrue);
      c.setKitchen(name: 'Fixed Kitchen', bio: c.bio);
      c.setIdPhoto(kTestPhoto);
      c.addKitchenPhoto(kTestPhoto);
      c.setHygienePledge(true);
      await c.submit();

      final v = (await vendors.get('cook_rejected'))!;
      expect(v.kitchenName, 'Fixed Kitchen');
      expect(v.verificationStatus, VerificationStatus.pending);
      expect(v.isVerified, isFalse);
      expect(v.rejectionReason, isNull);
      expect(v.idPhotoPath, 'vendors/cook_rejected/private/id.jpg');
      expect(storage.uploaded, hasLength(2));
    });

    test('resubmitting prefills the text but asks for the photos again', () async {
      final vendors = MockVendorRepository();
      final rejected = (await vendors.get('cook_rejected'))!;
      final c = OnboardingController(vendors: vendors, storage: MockOnboardingStorage(), geocoder: fakeGeocoder())
        ..setUser('cook_rejected');
      c.prefillFrom(rejected);
      expect(c.kitchenName, rejected.kitchenName);
      expect(c.address, rejected.address);
      expect(c.step1Valid, isTrue);
      expect(c.step2Valid, isFalse);
      expect(c.step3Valid, isFalse);
      // The stored location is reused as the starting pin.
      expect(c.pinned, isNotNull);
    });

    test('prefill ignores vendors that are not rejected and keeps edits on later refreshes', () async {
      final vendors = MockVendorRepository();
      final c = OnboardingController(vendors: vendors, storage: MockOnboardingStorage(), geocoder: fakeGeocoder())
        ..setUser('cook_rejected');
      c.prefillFrom(await vendors.get('cook_pending'));
      expect(c.isResubmission, isFalse);
      expect(c.kitchenName, isEmpty);

      final rejected = (await vendors.get('cook_rejected'))!;
      c.prefillFrom(rejected);
      c.setKitchen(name: 'Edited', bio: '');
      c.prefillFrom(rejected); // the session refreshes while she is typing
      expect(c.kitchenName, 'Edited');
    });

    test('the mock repository mirrors the rules: a new vendor must be pending', () async {
      final vendors = MockVendorRepository();
      final base = Vendor(
        uid: 'x',
        kitchenName: 'K',
        bio: '',
        address: 'A',
        geo: const GeoData(lat: 0, lng: 0, geohash: ''),
      );
      expect(() => vendors.create(base.copyWith(isVerified: true)), throwsStateError);
      await vendors.create(base);
      expect(() => vendors.create(base), throwsStateError); // already exists
    });
  });
}
