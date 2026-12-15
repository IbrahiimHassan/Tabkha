import 'package:go_router/go_router.dart';

import '../../features/admin/screens/admin_promo_codes_screen.dart';
import '../../features/admin/screens/admin_queue_screen.dart';
import '../../features/admin/screens/admin_shell.dart';
import '../../features/admin/screens/admin_vendors_screen.dart';
import '../../features/admin/screens/application_review_screen.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/cart/screens/cart_screen.dart';
import '../../features/checkout/screens/card_payment_screen.dart';
import '../../features/checkout/screens/checkout_screen.dart';
import '../../features/checkout/screens/order_placed_screen.dart';
import '../../features/dishes/screens/edit_dish_screen.dart';
import '../../features/dishes/screens/my_dishes_screen.dart';
import '../../features/discovery/screens/cook_profile_screen.dart';
import '../../features/discovery/dish_details_controller.dart';
import '../../features/discovery/screens/customer_home_screen.dart';
import '../../features/discovery/screens/dish_details_screen.dart';
import '../../features/discovery/screens/nearby_map_screen.dart';
import '../../features/discovery/screens/preferences_screen.dart';
import '../../features/discovery/screens/search_screen.dart';
import '../../features/discovery/search_controller.dart';
import '../../features/orders/screens/cook_dashboard_screen.dart';
import '../../features/orders/screens/cook_order_details_screen.dart';
import '../../features/orders/screens/incoming_orders_screen.dart';
import '../../features/orders/screens/order_tracking_screen.dart';
import '../../features/orders/screens/order_history_screen.dart';
import '../../features/earnings/screens/earnings_screen.dart';
import '../../features/premium/screens/premium_plan_screen.dart';
import '../../features/premium/screens/weekly_insight_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/reviews/screens/rate_order_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/vendor_onboarding/screens/onboarding_location_screen.dart';
import '../../features/vendor_onboarding/screens/onboarding_step1_screen.dart';
import '../../features/vendor_onboarding/screens/onboarding_step2_screen.dart';
import '../../features/vendor_onboarding/screens/onboarding_step3_screen.dart';
import '../../features/vendor_onboarding/screens/rejected_screen.dart';
import '../../features/snap_speak/screens/review_listing_screen.dart';
import '../../features/snap_speak/screens/snap_speak_screen.dart';
import '../../features/vendor_onboarding/screens/suspended_screen.dart';
import '../../features/vendor_onboarding/screens/under_review_screen.dart';
import 'app_routes.dart';
import 'route_guard.dart';

GoRouter buildRouter(AuthController auth) {
  return GoRouter(
    initialLocation: AppPaths.splash,
    refreshListenable: RouteRefresh(auth, () => auth.session),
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
        path: AppPaths.profile,
        name: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppPaths.editProfile,
        name: AppRoutes.editProfile,
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppPaths.myDishes,
        name: AppRoutes.myDishes,
        builder: (_, _) => const MyDishesScreen(),
      ),
      GoRoute(
        path: AppPaths.snapCapture,
        name: AppRoutes.snapCapture,
        builder: (_, _) => const SnapSpeakScreen(),
      ),
      GoRoute(
        path: AppPaths.snapReview,
        name: AppRoutes.snapReview,
        builder: (_, _) => const ReviewListingScreen(),
      ),
      GoRoute(
        path: AppPaths.editDish,
        name: AppRoutes.editDish,
        builder: (_, state) =>
            EditDishScreen(dishId: state.pathParameters['dishId']!),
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
      GoRoute(
        path: AppPaths.rateOrder,
        name: AppRoutes.rateOrder,
        builder: (_, state) =>
            RateOrderScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: AppPaths.orderTracking,
        name: AppRoutes.orderTracking,
        builder: (_, state) =>
            OrderTrackingScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: AppPaths.orderHistory,
        name: AppRoutes.orderHistory,
        builder: (_, _) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: AppPaths.earnings,
        name: AppRoutes.earnings,
        builder: (_, _) => const EarningsScreen(),
      ),
      GoRoute(
        path: AppPaths.premiumPlan,
        name: AppRoutes.premiumPlan,
        builder: (_, _) => const PremiumPlanScreen(),
      ),
      GoRoute(
        path: AppPaths.weeklyInsight,
        name: AppRoutes.weeklyInsight,
        builder: (_, _) => const WeeklyInsightScreen(),
      ),
      GoRoute(
        path: AppPaths.customerHome,
        name: AppRoutes.customerHome,
        builder: (_, _) => const CustomerHomeScreen(),
      ),
      GoRoute(
        path: AppPaths.cookProfile,
        name: AppRoutes.cookProfile,
        builder: (_, state) => CookProfileScreen(
          vendorId: state.pathParameters['vendorId']!,
          distanceKm: state.extra is double ? state.extra as double : null,
        ),
      ),
      GoRoute(
        path: AppPaths.search,
        name: AppRoutes.search,
        builder: (_, state) => SearchScreen(
          args: state.extra is SearchArgs
              ? state.extra as SearchArgs
              : const SearchArgs(),
        ),
      ),
      GoRoute(
        path: AppPaths.nearbyMap,
        name: AppRoutes.nearbyMap,
        builder: (_, state) => NearbyMapScreen(
          args: state.extra is NearbyMapArgs
              ? state.extra as NearbyMapArgs
              : const NearbyMapArgs(cooks: []),
        ),
      ),
      GoRoute(
        path: AppPaths.preferences,
        name: AppRoutes.preferences,
        builder: (_, _) => const PreferencesScreen(),
      ),
      GoRoute(
        path: AppPaths.dishDetails,
        name: AppRoutes.dishDetails,
        builder: (_, state) => DishDetailsScreen(
          dishId: state.pathParameters['dishId']!,
          fromVendorId: switch (state.extra) {
            FromCookProfile(:final vendorId) => vendorId,
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: AppPaths.cookDashboard,
        name: AppRoutes.cookDashboard,
        builder: (_, _) => const CookDashboardScreen(),
      ),
      GoRoute(
        path: AppPaths.incomingOrders,
        name: AppRoutes.incomingOrders,
        builder: (_, _) => const IncomingOrdersScreen(),
      ),
      GoRoute(
        path: AppPaths.cookOrderDetails,
        name: AppRoutes.cookOrderDetails,
        builder: (_, state) =>
            CookOrderDetailsScreen(orderId: state.pathParameters['orderId']!),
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
        builder: (_, _) => const OnboardingStep1Screen(),
      ),
      GoRoute(
        path: AppPaths.onboardingLocation,
        name: AppRoutes.onboardingLocation,
        builder: (_, _) => const OnboardingLocationScreen(),
      ),
      GoRoute(
        path: AppPaths.onboardingStep2,
        name: AppRoutes.onboardingStep2,
        builder: (_, _) => const OnboardingStep2Screen(),
      ),
      GoRoute(
        path: AppPaths.onboardingStep3,
        name: AppRoutes.onboardingStep3,
        builder: (_, _) => const OnboardingStep3Screen(),
      ),
      // Admin (AL-2): bottom-nav shell; route_guard keeps /admin/* admin-only.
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.adminProfile,
                name: AppRoutes.adminProfile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppPaths.adminApplicationReview,
        name: AppRoutes.adminApplicationReview,
        builder: (_, state) => ApplicationReviewScreen(
          vendorId: state.pathParameters['vendorId']!,
        ),
      ),
    ],
  );
}
