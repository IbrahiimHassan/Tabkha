import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/l10n/app_localizations.dart';
import 'core/l10n/text_scale_controller.dart';
import 'core/models/enums.dart';
import 'core/orders/local_order_repository.dart';
import 'core/orders/order_repository.dart';
import 'core/promo_codes/mock_promo_code_repository.dart';
import 'core/settings/settings_controller.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/users/mock_user_repository.dart';
import 'core/users/user_repository.dart';
import 'core/vendors/mock_vendor_repository.dart';
import 'core/vendors/vendor_repository.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';
import 'features/cart/cart_controller.dart';
import 'features/cart/cart_demo_data.dart';
import 'features/cart/cart_storage.dart';
import 'features/checkout/checkout_controller.dart';
import 'features/checkout/checkout_repository.dart';
import 'firebase_options.dart';
import 'services/firestore/firebase_auth_repository.dart';
import 'services/firestore/firestore_user_repository.dart';
import 'services/firestore/firestore_vendor_repository.dart';

/// Run with `--dart-define=MOCK=true` for a fake backend. Carts and preview
/// orders still persist locally in Hive.
const bool kUseMockBackend = bool.fromEnvironment('MOCK');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AuthRepository auth;
  final UserRepository users;
  final VendorRepository vendors;
  if (kUseMockBackend) {
    auth = MockAuthRepository(seeded: true);
    users = MockUserRepository();
    vendors = MockVendorRepository();
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    auth = FirebaseAuthRepository();
    users = FirestoreUserRepository();
    vendors = FirestoreVendorRepository();
  }

  final prefs = await SharedPreferences.getInstance();
  await Hive.initFlutter();
  final cartBox = await Hive.openBox<dynamic>(
    kUseMockBackend ? 'tabkha_mock_carts' : 'tabkha_carts',
  );
  final orderBox = kUseMockBackend
      ? await Hive.openBox<dynamic>('tabkha_mock_orders')
      : null;
  runApp(
    TabkhaApp(
      auth: AuthController(
        auth,
        users,
        vendors,
        minSplash: const Duration(seconds: 10),
      ),
      settings: SettingsController(prefs),
      cartStorage: HiveCartStorage(cartBox),
      useMockCartData: kUseMockBackend,
      previewOrders: LocalOrderRepository(box: orderBox),
    ),
  );
}

class TabkhaApp extends StatefulWidget {
  const TabkhaApp({
    super.key,
    required this.auth,
    this.settings,
    this.useGoogleFonts = true,
    this.cartStorage,
    this.useMockCartData = false,
    this.previewOrders,
  });
  final AuthController auth;
  final SettingsController? settings;
  final bool useGoogleFonts;
  final CartStorage? cartStorage;
  final bool useMockCartData;
  final LocalOrderRepository? previewOrders;

  @override
  State<TabkhaApp> createState() => _TabkhaAppState();
}

class _TabkhaAppState extends State<TabkhaApp> {
  late final _router = buildRouter(widget.auth);
  late final SettingsController _settings =
      widget.settings ?? SettingsController();
  late final CartController _cart = CartController(
    storage: widget.cartStorage ?? MemoryCartStorage(),
    promos: widget.useMockCartData ? MockPromoCodeRepository() : null,
    demoCart: widget.useMockCartData ? demoCart : null,
  );
  late final LocalOrderRepository _orders =
      widget.previewOrders ?? LocalOrderRepository();
  late final CheckoutController _checkout = CheckoutController(
    cart: _cart,
    repository: widget.useMockCartData
        ? PreviewCheckoutRepository(_orders)
        : const UnavailableCheckoutRepository(),
  );

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_syncCartCustomer);
    _syncCartCustomer();
  }

  void _syncCartCustomer() {
    final user = widget.auth.session.user;
    unawaited(
      _cart.setCustomer(user?.role == UserRole.customer ? user!.uid : null),
    );
  }

  @override
  void dispose() {
    widget.auth.removeListener(_syncCartCustomer);
    _checkout.dispose();
    _cart.dispose();
    if (widget.previewOrders == null) _orders.dispose();
    _router.dispose();
    if (widget.settings == null) _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.auth),
        ChangeNotifierProvider.value(value: _cart),
        ChangeNotifierProvider.value(value: _checkout),
        Provider<OrderRepository>.value(value: _orders),
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider<TextScaleController>.value(value: _settings),
      ],
      child: Consumer<SettingsController>(
        builder: (context, scale, _) => MaterialApp.router(
          title: 'Tabkha',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
          routerConfig: _router,
          locale: scale.locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => scale.wrap(context, child!),
        ),
      ),
    );
  }
}
