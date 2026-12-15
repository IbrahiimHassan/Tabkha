import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileCoordinates, TileLayer, TileProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart' as http_testing;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/snap_speak/draft_storage.dart';
import 'package:tabkha/features/snap_speak/image_labeler.dart';
import 'package:tabkha/features/snap_speak/listing_service.dart';
import 'package:tabkha/features/snap_speak/voice_recorder.dart';
import 'package:tabkha/features/profile/profile_photo_storage.dart';
import 'package:tabkha/features/vendor_onboarding/onboarding_storage.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/discovery/location_source.dart';
import 'package:tabkha/features/vendor_onboarding/photo_picker.dart';
import 'package:tabkha/main.dart';
import 'package:tabkha/services/location/geocoding_service.dart';

import 'fake_checkout_repository.dart';

/// Everything a widget test needs to drive the app against in-memory data.
class TestApp {
  TestApp({
    required this.auth,
    required this.users,
    required this.vendors,
    required this.controller,
    required this.settings,
    required this.prefs,
    required this.dishes,
    required this.storage,
    required this.profilePhotos,
    required this.picker,
    required this.listing,
    required this.recorder,
    required this.snapStorage,
    required this.labeler,
  });

  final MockAuthRepository auth;
  final MockUserRepository users;
  final MockVendorRepository vendors;
  final AuthController controller;
  final SettingsController settings;
  final SharedPreferences prefs;
  final MockDishRepository dishes;
  final MockOnboardingStorage storage;
  final MockProfilePhotoStorage profilePhotos;
  final FakePhotoPicker picker;
  final MockListingService listing;
  final FakeVoiceRecorder recorder;
  final MemorySnapDraftStorage snapStorage;
  final FakeImageLabeler labeler;
}

/// Returns canned on-device labels.
class FakeImageLabeler implements DishImageLabeler {
  List<String> labels = ['Food', 'Rice'];
  bool throws = false;
  int calls = 0;

  @override
  Future<List<String>> label(Uint8List photo) async {
    calls++;
    if (throws) throw StateError('mlkit failed');
    return labels;
  }
}

/// Stands in for the microphone.
class FakeVoiceRecorder implements VoiceRecorder {
  /// False simulates a denied microphone permission.
  bool allowed = true;
  bool recording = false;
  int started = 0;
  int cancelled = 0;

  @override
  Future<bool> start() async {
    if (!allowed) return false;
    recording = true;
    started++;
    return true;
  }

  @override
  Future<VoiceClip?> stop() async {
    recording = false;
    return VoiceClip(Uint8List.fromList([1, 2, 3, 4]));
  }

  @override
  Future<void> cancel() async {
    recording = false;
    cancelled++;
  }

  @override
  Future<void> dispose() async {}
}

/// Hands out queued photos instead of opening the camera or gallery.
class FakePhotoPicker implements PhotoPicker {
  final List<Uint8List?> queue = [];
  final List<PhotoSource> requested = [];
  bool throws = false;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    requested.add(source);
    if (throws) throw StateError('camera unavailable');
    return queue.isEmpty ? null : queue.removeAt(0);
  }
}

/// A valid 1x1 PNG, so Image.memory can decode it.
final Uint8List kTestPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Serves a 1x1 picture for every map tile so no network is used.
class _FakeMapTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(kTestPhoto);
}

/// Geocoder backed by a canned HTTP response.
GeocodingService fakeGeocoder({
  int status = 200,
  String? body,
  bool throws = false,
}) => GeocodingService(
  client: http_testing.MockClient((http.Request r) async {
    if (throws) throw http.ClientException('offline');
    if (r.url.path == '/reverse') {
      // Reverse geocoding (a pin on the map): one address object.
      return http.Response(
        body ?? jsonEncode({'display_name': '12 Tahrir St, Cairo'}),
        status,
      );
    }
    return http.Response(
      body ??
          jsonEncode([
            {'lat': '30.0444', 'lon': '31.2357'},
          ]),
      status,
    );
  }),
);

/// Pumps the whole app (seeded mock backend, no network fonts) and waits for
/// the splash to finish.
Future<TestApp> pumpTabkha(
  WidgetTester tester, {
  MockAuthRepository? auth,
  Map<String, Object> storedPrefs = const {},
  bool seedCart = false,
  GeocodingService? geocoder,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(storedPrefs);
  final prefs = await SharedPreferences.getInstance();

  final authRepo = auth ?? MockAuthRepository(seeded: true);
  final users = MockUserRepository();
  final vendors = MockVendorRepository();
  final controller = AuthController(authRepo, users, vendors);
  addTearDown(controller.dispose);
  final settings = SettingsController(prefs);
  final orders = LocalOrderRepository();
  addTearDown(orders.dispose);
  final dishes = MockDishRepository();
  final storage = MockOnboardingStorage();
  final profilePhotos = MockProfilePhotoStorage();
  final picker = FakePhotoPicker();
  final listing = MockListingService(
    dishes,
    uid: () => controller.session.user!.uid,
  );
  final recorder = FakeVoiceRecorder();
  final snapStorage = MemorySnapDraftStorage();
  final labeler = FakeImageLabeler();

  await tester.pumpWidget(
    TabkhaApp(
      auth: controller,
      settings: settings,
      dishes: dishes,
      vendors: vendors,
      onboardingStorage: storage,
      profilePhotos: profilePhotos,
      photoPicker: picker,
      mapTiles: _FakeMapTiles(),
      locationSource: const NoLocationSource(),
      listingService: listing,
      voiceRecorder: recorder,
      imageLabeler: labeler,
      draftStorage: snapStorage,
      geocoder: geocoder ?? fakeGeocoder(),
      useGoogleFonts: false,
      initialCart: seedCart ? demoCart : null,
      orderCache: orders,
      checkoutRepository: FakeCheckoutRepository(orders),
    ),
  );
  await tester.pumpAndSettle();
  return TestApp(
    auth: authRepo,
    users: users,
    vendors: vendors,
    controller: controller,
    settings: settings,
    prefs: prefs,
    dishes: dishes,
    storage: storage,
    profilePhotos: profilePhotos,
    picker: picker,
    listing: listing,
    recorder: recorder,
    snapStorage: snapStorage,
    labeler: labeler,
  );
}

/// Logs in through the real login screen.
Future<void> loginAs(
  WidgetTester tester,
  String email, {
  String password = 'password123',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
}

/// Puts the demo dishes in the signed-in customer's cart (the app itself no
/// longer has a "load test cart" button) and opens the cart from Home's bar.
Future<void> openDemoCart(WidgetTester tester) async {
  final context = tester.element(find.byType(Scaffold).first);
  await context.read<CartController>().loadTestCart();
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('cart-button')));
  await tester.pumpAndSettle();
}

/// The Profile tab of the bottom navigation (customer, cook or admin). The
/// top-right profile icon no longer exists.
Finder profileTab() => find.byWidgetPredicate(
      (w) => w.key == const ValueKey('stitch-nav-profile') || w.key == const Key('admin-nav-profile'),
      description: 'Profile tab',
    );
