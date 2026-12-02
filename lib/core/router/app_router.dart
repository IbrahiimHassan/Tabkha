import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/placeholder_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/cart/screens/cart_screen.dart';
import '../../features/checkout/screens/card_payment_screen.dart';
import '../../features/checkout/screens/checkout_screen.dart';
import '../../features/checkout/screens/order_placed_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/vendor_onboarding/screens/rejected_screen.dart';
import '../../features/vendor_onboarding/screens/suspended_screen.dart';
import '../../features/vendor_onboarding/screens/under_review_screen.dart';
import '../l10n/app_localizations.dart';
import 'app_routes.dart';
import 'route_guard.dart';

GoRouter buildRouter(AuthController auth) {
  Widget placeholder(String Function(AppLocalizations) title) => Builder(
    builder: (c) => PlaceholderScreen(title: title(AppLocalizations.of(c))),
  );

  return GoRouter(
    initialLocation: AppPaths.splash,
    refreshListenable: auth,
    redirect: (context, state) => resolveRedirect(auth.session, state.uri.path),
    routes: [
      GoRoute(
        path: AppPaths.splash,
        name: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppPaths.login,
        name: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: AppPaths.register,
        name: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppPaths.forgotPassword,
        name: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppPaths.settings,
        name: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppPaths.cookSettings,
        name: AppRoutes.cookSettings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppPaths.cart,
        name: AppRoutes.cart,
        builder: (_, _) => const CartScreen(),
      ),
      GoRoute(
        path: AppPaths.checkout,
        name: AppRoutes.checkout,
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: AppPaths.cardPayment,
        name: AppRoutes.cardPayment,
        builder: (_, _) => const CardPaymentScreen(),
      ),
      GoRoute(
        path: AppPaths.orderPlaced,
        name: AppRoutes.orderPlaced,
        builder: (_, state) =>
            OrderPlacedScreen(orderId: state.pathParameters['orderId']!),
      ),
      // Destinations owned by other stories: placeholders until they are built.
      GoRoute(
        path: AppPaths.customerHome,
        name: AppRoutes.customerHome,
        builder: (_, _) => placeholder((l) => l.customerHomeTitle),
      ),
      GoRoute(
        path: AppPaths.cookDashboard,
        name: AppRoutes.cookDashboard,
        builder: (_, _) => placeholder((l) => l.cookDashboardTitle),
      ),
      GoRoute(
        path: AppPaths.underReview,
        name: AppRoutes.underReview,
        builder: (_, _) => const UnderReviewScreen(),
      ),
      GoRoute(
        path: AppPaths.rejected,
        name: AppRoutes.rejected,
        builder: (_, _) => const RejectedScreen(),
      ),
      GoRoute(
        path: AppPaths.suspended,
        name: AppRoutes.suspended,
        builder: (_, _) => const SuspendedScreen(),
      ),
      GoRoute(
        path: AppPaths.onboardingStep1,
        name: AppRoutes.onboardingStep1,
        builder: (_, _) => placeholder((l) => l.onboardingTitle),
      ),
      GoRoute(
        path: AppPaths.adminQueue,
        name: AppRoutes.adminQueue,
        builder: (_, _) => placeholder((l) => l.adminQueueTitle),
      ),
    ],
  );
}
