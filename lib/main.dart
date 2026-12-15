import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/l10n/app_localizations.dart';
import 'core/insights/insight_repository.dart';
import 'core/insights/mock_insight_repository.dart';
import 'core/ledger/ledger_repository.dart';
import 'core/ledger/mock_ledger_repository.dart';
import 'core/subscriptions/subscription_repository.dart';
import 'core/subscriptions/mock_subscription_repository.dart';
import 'core/dishes/dish_repository.dart';
import 'core/dishes/mock_dish_repository.dart';
import 'core/l10n/text_scale_controller.dart';
import 'core/models/enums.dart';
import 'core/orders/local_order_repository.dart';
import 'core/orders/order_repository.dart';
import 'core/preferences/mock_preferences_repository.dart';
import 'core/preferences/preferences_repository.dart';
import 'core/promo_codes/mock_promo_code_repository.dart';
import 'core/promo_codes/promo_code_repository.dart';
import 'core/recommendations/mock_recommendation_repository.dart';
import 'core/recommendations/recommendation_repository.dart';
import 'core/reviews/mock_review_repository.dart';
import 'core/reviews/review_repository.dart';
import 'core/settings/settings_controller.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/users/mock_user_repository.dart';
import 'core/users/user_repository.dart';
import 'core/vendors/mock_vendor_repository.dart';
import 'core/vendor_stats/mock_vendor_stats_repository.dart';
import 'core/vendor_stats/vendor_stats_repository.dart';
import 'core/vendors/vendor_repository.dart';
import 'features/admin/id_photo_source.dart';
import 'features/admin/mock_vendor_status_trigger.dart';
import 'features/admin/verification_writer.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';
import 'features/cart/cart_controller.dart';
import 'features/cart/cart_storage.dart';
import 'features/cart/cart_state.dart';
import 'features/checkout/checkout_controller.dart';
import 'features/checkout/checkout_repository.dart';
import 'features/discovery/location_source.dart';
import 'features/discovery/kitchen_source.dart';
import 'features/discovery/nearby_cooks_source.dart';
import 'features/discovery/recommendation_refresher.dart';
import 'features/reviews/order_rated_marker.dart';
import 'features/orders/cook_orders_controller.dart';
import 'features/snap_speak/draft_storage.dart';
import 'features/snap_speak/image_labeler.dart';
import 'features/snap_speak/listing_service.dart';
import 'features/snap_speak/snap_speak_controller.dart';
import 'features/snap_speak/voice_recorder.dart';
import 'features/vendor_onboarding/onboarding_controller.dart';
import 'features/profile/profile_photo_storage.dart';
import 'features/vendor_onboarding/onboarding_storage.dart';
import 'features/vendor_onboarding/photo_picker.dart';
import 'firebase_options.dart';
import 'services/fcm/push_token_registrar.dart';
import 'services/fcm/push_notification_service.dart';
import 'services/fcm/notification_host.dart';
import 'services/functions/firebase_listing_service.dart';
import 'services/functions/firebase_recommendation_refresher.dart';
import 'services/media/mlkit_image_labeler.dart';
import 'services/media/record_voice_recorder.dart';
import 'services/firestore/firebase_auth_repository.dart';
import 'services/firestore/firebase_checkout_repository.dart';
import 'services/firestore/firebase_order_repository.dart';
import 'services/firestore/firestore_insight_repository.dart';
import 'services/firestore/firestore_ledger_repository.dart';
import 'services/firestore/firestore_subscription_repository.dart';
import 'services/firestore/firestore_kitchen_source.dart';
import 'services/firestore/firestore_nearby_cooks_source.dart';
import 'services/firestore/firestore_preferences_repository.dart';
import 'services/firestore/firestore_promo_code_repository.dart';
import 'services/functions/callable_promo_code_repository.dart';
import 'services/functions/firebase_order_contact_source.dart';
import 'features/orders/order_contact.dart';
import 'services/firestore/firestore_review_repository.dart';
import 'services/firestore/firestore_recommendation_repository.dart';
import 'services/firestore/firestore_vendor_stats_repository.dart';
import 'services/firestore/firestore_dish_repository.dart';
import 'services/firestore/firestore_user_repository.dart';
import 'services/firestore/firestore_verification_writer.dart';
import 'services/firestore/firestore_vendor_repository.dart';
import 'services/location/geocoding_service.dart';
import 'services/mock/mock_commerce.dart';
import 'services/media/image_picker_photo_picker.dart';
import 'services/storage/firebase_id_photo_source.dart';
import 'services/storage/firebase_onboarding_storage.dart';
import 'services/storage/firebase_profile_photo_storage.dart';

/// Run with `--dart-define=MOCK=true` to use in-memory data (no Firebase).
const bool kUseMockBackend = bool.fromEnvironment('MOCK');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AuthRepository auth;
  final UserRepository users;
  final VendorRepository vendors;
  final DishRepository dishes;
  final OnboardingStorage onboardingStorage;
  final ProfilePhotoStorage profilePhotos;
  final NearbyCooksSource? nearbyCooks;
  final VendorStatsRepository vendorStats;
  final RecommendationRepository recommendations;
  final PushTokenRegistrar pushTokens;
  final PushNotificationService notifications;
  if (kUseMockBackend) {
    pushTokens = const NoopPushTokenRegistrar();
    notifications = const NoopPushNotificationService();
    auth = MockAuthRepository(seeded: true);
    users = MockUserRepository();
    vendors = MockVendorRepository();
    dishes = MockDishRepository();
    onboardingStorage = MockOnboardingStorage();
    profilePhotos = MockProfilePhotoStorage();
    nearbyCooks = null; // TabkhaApp reads the mock vendors live.
    vendorStats = MockVendorStatsRepository();
    recommendations = MockRecommendationRepository();
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    pushTokens = FirebasePushTokenRegistrar();
    notifications = FirebasePushNotificationService();
    auth = FirebaseAuthRepository()
      ..beforeSessionChange = pushTokens.unregister
      ..restorePushRegistration = pushTokens.register;
    users = FirestoreUserRepository();
    vendors = FirestoreVendorRepository();
    dishes = FirestoreDishRepository();
    onboardingStorage = FirebaseOnboardingStorage();
    profilePhotos = FirebaseProfilePhotoStorage();
    nearbyCooks = FirestoreNearbyCooksSource();
    vendorStats = FirestoreVendorStatsRepository();
    recommendations = FirestoreRecommendationRepository();
  }

  final prefs = await SharedPreferences.getInstance();
  await Hive.initFlutter();
  final cartBox = await Hive.openBox<dynamic>(
    kUseMockBackend ? 'tabkha_mock_carts' : 'tabkha_carts',
  );
  final snapBox = await Hive.openBox<dynamic>(
    kUseMockBackend ? 'tabkha_mock_snap_drafts' : 'tabkha_snap_drafts',
  );
  final orderBox = await Hive.openBox<dynamic>(
    kUseMockBackend ? 'tabkha_mock_orders' : 'tabkha_orders',
  );
  final orders = LocalOrderRepository(box: orderBox);
  final cartStorage = HiveCartStorage(cartBox);
  final MockCommerce? mockCommerce;
  if (kUseMockBackend) {
    mockCommerce = MockCommerce(
      orders: orders,
      vendors: vendors,
      dishes: dishes,
      promos: MockPromoCodeRepository(),
    );
    await mockCommerce.initialize(
      carts: cartStorage,
      customerIds: cartBox.keys.whereType<String>().toList(),
    );
  } else {
    mockCommerce = null;
  }
  runApp(
    TabkhaApp(
      auth: AuthController(
        auth,
        users,
        vendors,
        minSplash: const Duration(seconds: 10),
      ),
      settings: SettingsController(prefs),
      mockCommerce: mockCommerce,
      dishes: dishes,
      vendors: vendors,
      onboardingStorage: onboardingStorage,
      profilePhotos: profilePhotos,
      nearbyCooks: nearbyCooks,
      mockVendorTrigger: kUseMockBackend,
      vendorStats: vendorStats,
      recommendations: recommendations,
      kitchens: kUseMockBackend ? null : FirestoreKitchenSource(),
      users: users,
      verificationWriter: kUseMockBackend
          ? null
          : FirestoreVerificationWriter(),
      idPhotos: kUseMockBackend ? null : FirebaseIdPhotoSource(),
      promoCodes: mockCommerce?.promos ?? FirestorePromoCodeRepository(),
      preferences: kUseMockBackend ? null : FirestorePreferencesRepository(),
      orderRatedMarker: kUseMockBackend ? null : const ServerOrderRatedMarker(),
      recommendationRefresher: kUseMockBackend
          ? null
          : FirebaseRecommendationRefresher(),
      reviews: kUseMockBackend
          ? MockReviewRepository()
          : FirestoreReviewRepository(),
      photoPicker: ImagePickerPhotoPicker(),
      listingService: kUseMockBackend ? null : FirebaseListingService(),
      voiceRecorder: RecordVoiceRecorder(),
      imageLabeler: MlKitImageLabeler(),
      draftStorage: HiveSnapDraftStorage(snapBox),
      pushTokens: pushTokens,
      notifications: notifications,
      cartStorage: cartStorage,
      orderCache: orders,
      orders: kUseMockBackend ? orders : FirebaseOrderRepository(),
      ledger: kUseMockBackend ? null : FirestoreLedgerRepository(),
      subscriptions: kUseMockBackend ? null : FirestoreSubscriptionRepository(),
      insights: kUseMockBackend ? null : FirestoreInsightRepository(),
      checkoutRepository:
          mockCommerce?.checkout ?? FirebaseCheckoutRepository(cache: orders),
    ),
  );
}

class TabkhaApp extends StatefulWidget {
  const TabkhaApp({
    super.key,
    required this.auth,
    this.settings,
    this.dishes,
    this.vendors,
    this.onboardingStorage,
    this.profilePhotos,
    this.photoPicker,
    this.mapTiles,
    this.locationSource,
    this.orderContact,
    this.geocoder,
    this.pushTokens,
    this.notifications,
    this.listingService,
    this.voiceRecorder,
    this.imageLabeler,
    this.draftStorage,
    this.useGoogleFonts = true,
    this.cartStorage,
    this.initialCart,
    this.orderCache,
    this.orders,
    this.checkoutRepository,
    this.nearbyCooks,
    this.vendorStats,
    this.recommendations,
    this.kitchens,
    this.reviews,
    this.users,
    this.verificationWriter,
    this.idPhotos,
    this.mockVendorTrigger = true,
    this.promoCodes,
    this.recommendationRefresher,
    this.preferences,
    this.orderRatedMarker,
    this.mockCommerce,
    this.ledger,
    this.subscriptions,
    this.insights,
  });
  final AuthController auth;
  final MockCommerce? mockCommerce;
  final SettingsController? settings;

  /// Defaults to in-memory seed dishes when not supplied (tests).
  final DishRepository? dishes;

  /// Cook onboarding (IB-9). Default to in-memory fakes when not supplied (tests).
  final VendorRepository? vendors;
  final OnboardingStorage? onboardingStorage;
  final ProfilePhotoStorage? profilePhotos;
  final PhotoPicker? photoPicker;

  /// Map tile source; null means OpenStreetMap over the network. Tests pass a
  /// fake so no network is used.
  final TileProvider? mapTiles;

  /// Where the phone is, for the cook's map pin; null means the real GPS.
  final LocationSource? locationSource;

  /// Where the customer gets the cook's phone once the order is accepted.
  final OrderContactSource? orderContact;
  final GeocodingService? geocoder;

  /// Saves the device push token for the signed-in user. No-op when omitted.
  final PushTokenRegistrar? pushTokens;
  final PushNotificationService? notifications;

  /// Snap & Speak (IB-10/11). Default to in-memory fakes when not supplied.
  final ListingService? listingService;
  final VoiceRecorder? voiceRecorder;
  final DishImageLabeler? imageLabeler;
  final SnapDraftStorage? draftStorage;
  final bool useGoogleFonts;
  final CartStorage? cartStorage;
  final CartState? initialCart;
  final LocalOrderRepository? orderCache;
  final OrderRepository? orders;
  final LedgerRepository? ledger;
  final SubscriptionRepository? subscriptions;
  final InsightRepository? insights;
  final CheckoutRepository? checkoutRepository;

  /// Customer Home (AL-4). Default to in-memory seed data when not supplied.
  final NearbyCooksSource? nearbyCooks;
  final VendorStatsRepository? vendorStats;
  final RecommendationRepository? recommendations;

  /// Cook Profile (AL-6). Defaults read [vendors] and in-memory reviews.
  final KitchenSource? kitchens;
  final ReviewRepository? reviews;

  /// Admin (AL-2). Default to in-memory users, a writer over [vendors] and
  /// no ID photos.
  final UserRepository? users;
  final VerificationWriter? verificationWriter;
  final IdPhotoSource? idPhotos;

  /// Mirrors the onVendorStatusChange Cloud Function on the in-memory
  /// vendors and dishes. Off with Firestore, where the function runs.
  final bool mockVendorTrigger;

  /// Admin promo codes (AL-9). Islam's collection; in-memory by default.
  final PromoCodeRepository? promoCodes;

  /// AL-10 background refresh of For You. No-op by default (MOCK, tests).
  final RecommendationRefresher? recommendationRefresher;

  /// Saved customer preferences (AL-5). In-memory seed data by default.
  final PreferencesRepository? preferences;

  /// AL-8: marks an order rated after its review. The server does it on
  /// Firestore; by default (MOCK, tests) the local orders are updated.
  final OrderRatedMarker? orderRatedMarker;

  @override
  State<TabkhaApp> createState() => _TabkhaAppState();
}

class _TabkhaAppState extends State<TabkhaApp> {
  late final _router = buildRouter(widget.auth);
  late final SettingsController _settings =
      widget.settings ?? SettingsController();
  late final DishRepository _dishes = widget.dishes ?? MockDishRepository();
  late final VendorRepository _vendors =
      widget.vendors ?? MockVendorRepository();
  late final OnboardingController _onboarding = OnboardingController(
    vendors: _vendors,
    storage: widget.onboardingStorage ?? MockOnboardingStorage(),
    geocoder: widget.geocoder,
  );
  late final SnapSpeakController _snap = SnapSpeakController(
    service:
        widget.listingService ??
        MockListingService(_dishes, uid: () => widget.auth.session.user!.uid),
    recorder: widget.voiceRecorder ?? _NoVoiceRecorder(),
    storage: widget.draftStorage ?? MemorySnapDraftStorage(),
    labeler: widget.imageLabeler ?? const NoImageLabeler(),
  );
  late final CartController _cart = CartController(
    storage: widget.cartStorage ?? MemoryCartStorage(),
    initialCart: widget.initialCart ?? widget.mockCommerce?.initialCart,
    promos: widget.mockCommerce?.promos ?? CallablePromoCodeRepository(),
  );

  late final LocalOrderRepository _orderCache =
      widget.orderCache ?? LocalOrderRepository();
  late final OrderRepository _orders =
      widget.orders ?? widget.mockCommerce?.orders ?? _orderCache;
  late final CookOrdersController _cookOrders = CookOrdersController(_orders);
  late final LedgerRepository _ledger =
      widget.ledger ?? MockLedgerRepository(_orders);
  late final SubscriptionRepository _subscriptions =
      widget.subscriptions ?? MockSubscriptionRepository();
  late final InsightRepository _insights =
      widget.insights ?? MockInsightRepository(orders: _orders);
  late final NearbyCooksSource _nearbyCooks =
      widget.nearbyCooks ?? MockNearbyCooksSource.live(_vendors);
  late final VendorStatsRepository _vendorStats =
      widget.vendorStats ?? MockVendorStatsRepository();
  late final RecommendationRepository _recommendations =
      widget.recommendations ?? MockRecommendationRepository();
  late final KitchenSource _kitchens =
      widget.kitchens ?? VendorKitchenSource(_vendors);
  late final ReviewRepository _reviews =
      widget.reviews ?? MockReviewRepository();
  late final UserRepository _users = widget.users ?? MockUserRepository();
  late final VerificationWriter _verificationWriter =
      widget.verificationWriter ?? RepositoryVerificationWriter(_vendors);
  late final IdPhotoSource _idPhotos = widget.idPhotos ?? MemoryIdPhotoSource();
  MockVendorStatusTrigger? _vendorTrigger;
  late final PreferencesRepository _preferences =
      widget.preferences ?? MockPreferencesRepository();
  late final PromoCodeRepository _promoCodes =
      widget.promoCodes ?? MockPromoCodeRepository();
  late final CheckoutController _checkout = CheckoutController(
    cart: _cart,
    repository:
        widget.checkoutRepository ??
        widget.mockCommerce?.checkout ??
        const UnavailableCheckoutRepository(),
  );

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_syncCartCustomer);
    _syncCartCustomer();
    widget.auth.addListener(_syncCookOrders);
    _syncCookOrders();
    widget.auth.addListener(_syncOnboardingUser);
    _syncOnboardingUser();
    widget.auth.addListener(_syncPushToken);
    _syncPushToken();
    widget.auth.addListener(_syncSnapUser);
    _syncSnapUser();
    if (widget.mockVendorTrigger) {
      _vendorTrigger = MockVendorStatusTrigger(
        vendors: _vendors,
        dishes: _dishes,
      )..start();
    }
  }

  void _syncCartCustomer() {
    final user = widget.auth.session.user;
    unawaited(
      _cart.setCustomer(user?.role == UserRole.customer ? user!.uid : null),
    );
  }

  void _syncCookOrders() {
    final session = widget.auth.session;
    final verifiedCook =
        session.user?.role == UserRole.cook &&
        session.vendor?.isVerified == true &&
        session.vendor?.verificationStatus == VerificationStatus.verified;
    unawaited(_cookOrders.setVendor(verifiedCook ? session.user!.uid : null));
  }

  void _syncSnapUser() {
    final user = widget.auth.session.user;
    unawaited(_snap.setUser(user?.role == UserRole.cook ? user!.uid : null));
  }

  String? _pushTokenFor;
  late final PushTokenRegistrar _pushTokens =
      widget.pushTokens ?? const NoopPushTokenRegistrar();

  void _syncPushToken() {
    final uid = widget.auth.session.user?.uid;
    if (uid == _pushTokenFor) return;
    _pushTokenFor = uid;
    if (uid != null) {
      unawaited(_pushTokens.register(uid));
    } else {
      unawaited(_pushTokens.unregister());
    }
  }

  void _syncOnboardingUser() {
    final session = widget.auth.session;
    _onboarding
      ..setUser(session.user?.uid)
      ..prefillFrom(session.vendor);
  }

  @override
  void dispose() {
    widget.auth.removeListener(_syncCartCustomer);
    widget.auth.removeListener(_syncCookOrders);
    widget.auth.removeListener(_syncOnboardingUser);
    widget.auth.removeListener(_syncPushToken);
    widget.auth.removeListener(_syncSnapUser);
    _pushTokens.dispose();
    _vendorTrigger?.dispose();
    _snap.dispose();
    _onboarding.dispose();
    _checkout.dispose();
    _cookOrders.dispose();
    _cart.dispose();
    if (widget.orderCache == null) _orderCache.dispose();
    _router.dispose();
    if (widget.settings == null) _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DishRepository>.value(value: _dishes),
        Provider<TileProvider?>.value(value: widget.mapTiles),
        Provider<LocationSource?>.value(value: widget.locationSource),
        Provider<OrderContactSource?>.value(
          value:
              widget.orderContact ??
              (widget.mockCommerce != null
                  ? MockOrderContactSource()
                  : FirebaseOrderContactSource()),
        ),
        Provider<PhotoPicker>.value(
          value: widget.photoPicker ?? _NoPhotoPicker(),
        ),
        Provider<ProfilePhotoStorage>.value(
          value: widget.profilePhotos ?? MockProfilePhotoStorage(),
        ),
        ChangeNotifierProvider.value(value: _onboarding),
        ChangeNotifierProvider.value(value: _snap),
        ChangeNotifierProvider.value(value: widget.auth),
        ChangeNotifierProvider.value(value: _cart),
        ChangeNotifierProvider.value(value: _checkout),
        Provider<OrderRepository>.value(value: _orders),
        Provider<LedgerRepository>.value(value: _ledger),
        Provider<SubscriptionRepository>.value(value: _subscriptions),
        Provider<InsightRepository>.value(value: _insights),
        Provider<MockCommerce?>.value(value: widget.mockCommerce),
        ChangeNotifierProvider.value(value: _cookOrders),
        Provider<NearbyCooksSource>.value(value: _nearbyCooks),
        Provider<VendorStatsRepository>.value(value: _vendorStats),
        Provider<RecommendationRepository>.value(value: _recommendations),
        Provider<KitchenSource>.value(value: _kitchens),
        Provider<ReviewRepository>.value(value: _reviews),
        Provider<VendorRepository>.value(value: _vendors),
        Provider<UserRepository>.value(value: _users),
        Provider<VerificationWriter>.value(value: _verificationWriter),
        Provider<IdPhotoSource>.value(value: _idPhotos),
        Provider<PromoCodeRepository>.value(value: _promoCodes),
        Provider<PreferencesRepository>.value(value: _preferences),
        Provider<OrderRatedMarker>.value(
          value: widget.orderRatedMarker ?? LocalOrderRatedMarker(_orders),
        ),
        Provider<RecommendationRefresher>.value(
          value:
              widget.recommendationRefresher ??
              const NoRecommendationRefresher(),
        ),
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider<TextScaleController>.value(value: _settings),
      ],
      child: Consumer<SettingsController>(
        builder: (context, scale, _) {
          // The palette is global, so set it before anything is built, and
          // key the app on it so every screen rebuilds with the new colours.
          AppColors.dark = scale.isDark;
          return MaterialApp.router(
            key: ValueKey(scale.isDark),
            title: 'Tabkha',
            debugShowCheckedModeBanner: false,
            theme: scale.isDark
                ? AppTheme.dark(useGoogleFonts: widget.useGoogleFonts)
                : AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
            routerConfig: _router,
            locale: scale.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => scale.wrap(
              context,
              _DismissKeyboard(
                child: NotificationHost(
                  service:
                      widget.notifications ??
                      const NoopPushNotificationService(),
                  auth: widget.auth,
                  orders: _orders,
                  router: _router,
                  child: child!,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Used only when no picker is supplied (widget tests that never pick photos).
class _NoPhotoPicker implements PhotoPicker {
  @override
  Future<Uint8List?> pick(PhotoSource source) async => null;
}

/// Used only when no recorder is supplied (widget tests that never record).
class _NoVoiceRecorder implements VoiceRecorder {
  @override
  Future<bool> start() async => false;
  @override
  Future<VoiceClip?> stop() async => null;
  @override
  Future<void> cancel() async {}
  @override
  Future<void> dispose() async {}
}

/// Tapping anywhere outside a text field closes the keyboard, on every screen.
class _DismissKeyboard extends StatelessWidget {
  const _DismissKeyboard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
    child: child,
  );
}
