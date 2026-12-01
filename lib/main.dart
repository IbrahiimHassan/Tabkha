import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/l10n/app_localizations.dart';
import 'core/l10n/text_scale_controller.dart';
import 'core/settings/settings_controller.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/users/mock_user_repository.dart';
import 'core/users/user_repository.dart';
import 'core/vendors/mock_vendor_repository.dart';
import 'core/vendors/vendor_repository.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';
import 'firebase_options.dart';
import 'services/firestore/firebase_auth_repository.dart';
import 'services/firestore/firestore_user_repository.dart';
import 'services/firestore/firestore_vendor_repository.dart';

/// Run with `--dart-define=MOCK=true` to use in-memory data (no Firebase).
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
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    auth = FirebaseAuthRepository();
    users = FirestoreUserRepository();
    vendors = FirestoreVendorRepository();
  }

  final prefs = await SharedPreferences.getInstance();
  runApp(TabkhaApp(
    auth: AuthController(auth, users, vendors, minSplash: const Duration(seconds: 10)),
    settings: SettingsController(prefs),
  ));
}

class TabkhaApp extends StatefulWidget {
  const TabkhaApp({super.key, required this.auth, this.settings, this.useGoogleFonts = true});
  final AuthController auth;
  final SettingsController? settings;
  final bool useGoogleFonts;

  @override
  State<TabkhaApp> createState() => _TabkhaAppState();
}

class _TabkhaAppState extends State<TabkhaApp> {
  late final _router = buildRouter(widget.auth);
  late final SettingsController _settings = widget.settings ?? SettingsController();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.auth),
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
