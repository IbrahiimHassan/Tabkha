/// Shared go_router route names (Table 7) and paths. Everyone builds against these.
/// Path params: :vendorId, :dishId, :orderId.
class AppRoutes {
  AppRoutes._();

  // Shared
  static const splash = 'splash';
  static const login = 'login';
  static const register = 'register';
  static const forgotPassword = 'forgotPassword';
  static const profile = 'profile';
  static const editProfile = 'editProfile';
  static const settings = 'settings';

  // Customer
  static const customerHome = 'customerHome';
  static const search = 'search';
  static const nearbyMap = 'nearbyMap';
  static const cookProfile = 'cookProfile';
  static const dishDetails = 'dishDetails';
  static const cart = 'cart';
  static const checkout = 'checkout';
  static const cardPayment = 'cardPayment';
  static const orderPlaced = 'orderPlaced';
  static const orderTracking = 'orderTracking';
  static const orderHistory = 'orderHistory';
  static const rateOrder = 'rateOrder';
  static const preferences = 'preferences';

  // Cook
  static const onboardingStep1 = 'onboardingStep1';
  static const onboardingLocation = 'onboardingLocation';
  static const onboardingStep2 = 'onboardingStep2';
  static const onboardingStep3 = 'onboardingStep3';
  static const underReview = 'underReview';
  static const rejected = 'rejected';
  static const suspended = 'suspended';
  static const cookDashboard = 'cookDashboard';
  static const incomingOrders = 'incomingOrders';
  static const cookOrderDetails = 'cookOrderDetails';
  static const myDishes = 'myDishes';
  static const editDish = 'editDish';
  static const snapCapture = 'snapCapture';
  static const snapDescribe = 'snapDescribe';
  static const snapGenerating = 'snapGenerating';
  static const snapReview = 'snapReview';
  static const earnings = 'earnings';
  static const weeklyInsight = 'weeklyInsight';
  static const premiumPlan = 'premiumPlan';
  static const cookSettings = 'cookSettings';

  // Admin
  static const adminQueue = 'adminQueue';
  static const adminApplicationReview = 'adminApplicationReview';
  static const adminVendors = 'adminVendors';
  static const adminPromoCodes = 'adminPromoCodes';
  static const adminProfile = 'adminProfile';
}

class AppPaths {
  AppPaths._();

  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const settings = '/settings';

  static const customerHome = '/home';
  static const search = '/search';
  static const nearbyMap = '/map';
  static const cookProfile = '/kitchen/:vendorId';
  static const dishDetails = '/dish/:dishId';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const cardPayment = '/checkout/card';
  static const orderPlaced = '/order-placed/:orderId';
  static const orderTracking = '/orders/:orderId';
  static const orderHistory = '/orders';
  static const rateOrder = '/orders/:orderId/rate';
  static const preferences = '/preferences';

  static const onboardingStep1 = '/cook/onboarding/1';
  static const onboardingLocation = '/cook/onboarding/location';
  static const onboardingStep2 = '/cook/onboarding/2';
  static const onboardingStep3 = '/cook/onboarding/3';
  static const underReview = '/cook/under-review';
  static const rejected = '/cook/rejected';
  static const suspended = '/cook/suspended';
  static const cookDashboard = '/cook/dashboard';
  static const incomingOrders = '/cook/orders';
  static const cookOrderDetails = '/cook/orders/:orderId';
  static const myDishes = '/cook/dishes';
  static const editDish = '/cook/dishes/:dishId/edit';
  static const snapCapture = '/cook/snap/capture';
  static const snapDescribe = '/cook/snap/describe';
  static const snapGenerating = '/cook/snap/generating';
  static const snapReview = '/cook/snap/review';
  static const earnings = '/cook/earnings';
  static const weeklyInsight = '/cook/insight';
  static const premiumPlan = '/cook/premium';
  static const cookSettings = '/cook/settings';

  static const adminQueue = '/admin/queue';
  static const adminApplicationReview = '/admin/queue/:vendorId';
  static const adminVendors = '/admin/vendors';
  static const adminPromoCodes = '/admin/promo-codes';
  static const adminProfile = '/admin/profile';
}
