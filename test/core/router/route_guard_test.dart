import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/router/route_guard.dart';
import 'package:tabkha/features/auth/session.dart';

const _customer = AppUser(uid: 'c', role: UserRole.customer, name: 'C', phone: '+20');
const _cook = AppUser(uid: 'k', role: UserRole.cook, name: 'K', phone: '+20');
const _admin = AppUser(uid: 'a', role: UserRole.admin, name: 'A', phone: '+20', isAdmin: true);

Vendor _vendor(VerificationStatus s) => Vendor(
      uid: 'k',
      kitchenName: 'k',
      bio: '',
      address: '',
      geo: const GeoData(lat: 0, lng: 0, geohash: ''),
      verificationStatus: s,
      isVerified: s == VerificationStatus.verified,
    );

SessionState _cookIn(VerificationStatus s) => SessionState.signedIn(_cook, vendor: _vendor(s));

void main() {
  const unknown = SessionState.unknown();
  const out = SessionState.signedOut();
  const customer = SessionState.signedIn(_customer);
  const admin = SessionState.signedIn(_admin);

  group('session not yet known', () {
    test('everything goes to the splash screen', () {
      expect(resolveRedirect(unknown, AppPaths.login), AppPaths.splash);
      expect(resolveRedirect(unknown, AppPaths.customerHome), AppPaths.splash);
      expect(resolveRedirect(unknown, AppPaths.splash), isNull);
    });
  });

  group('signed out', () {
    test('only login, register and forgot password are reachable', () {
      for (final p in [AppPaths.login, AppPaths.register, AppPaths.forgotPassword]) {
        expect(resolveRedirect(out, p), isNull, reason: p);
      }
    });

    test('everything else redirects to login', () {
      for (final p in [
        AppPaths.splash,
        AppPaths.customerHome,
        AppPaths.cookDashboard,
        AppPaths.adminQueue,
        AppPaths.profile,
        '/orders/123',
      ]) {
        expect(resolveRedirect(out, p), AppPaths.login, reason: p);
      }
    });
  });

  group('customer', () {
    test('lands on customer home from splash and auth screens', () {
      expect(resolveRedirect(customer, AppPaths.splash), AppPaths.customerHome);
      expect(resolveRedirect(customer, AppPaths.login), AppPaths.customerHome);
      expect(resolveRedirect(customer, AppPaths.register), AppPaths.customerHome);
    });

    test('cannot open cook or admin routes', () {
      for (final p in [
        AppPaths.cookDashboard,
        AppPaths.incomingOrders,
        AppPaths.myDishes,
        AppPaths.snapCapture,
        AppPaths.adminQueue,
        AppPaths.adminPromoCodes,
      ]) {
        expect(resolveRedirect(customer, p), AppPaths.customerHome, reason: p);
      }
    });

    test('can open customer and shared routes, including a cook profile', () {
      for (final p in [
        AppPaths.customerHome,
        AppPaths.cart,
        AppPaths.checkout,
        '/orders/42',
        '/kitchen/cook_verified',
        AppPaths.profile,
        AppPaths.settings,
      ]) {
        expect(resolveRedirect(customer, p), isNull, reason: p);
      }
    });
  });

  group('cook by verification state', () {
    test('verified: dashboard home, cook routes open, onboarding closed', () {
      final s = _cookIn(VerificationStatus.verified);
      expect(resolveRedirect(s, AppPaths.login), AppPaths.cookDashboard);
      expect(resolveRedirect(s, AppPaths.myDishes), isNull);
      expect(resolveRedirect(s, AppPaths.incomingOrders), isNull);
      expect(resolveRedirect(s, AppPaths.onboardingStep1), AppPaths.cookDashboard);
    });

    test('verified cook is moved off the review, rejected and suspended screens', () {
      final s = _cookIn(VerificationStatus.verified);
      for (final p in [AppPaths.underReview, AppPaths.rejected, AppPaths.suspended]) {
        expect(resolveRedirect(s, p), AppPaths.cookDashboard, reason: p);
      }
    });

    test('status changes re-route the cook from the screen they are on', () {
      expect(resolveRedirect(_cookIn(VerificationStatus.pending), AppPaths.rejected), AppPaths.underReview);
      expect(resolveRedirect(_cookIn(VerificationStatus.rejected), AppPaths.underReview), AppPaths.rejected);
      expect(resolveRedirect(_cookIn(VerificationStatus.suspended), AppPaths.underReview), AppPaths.suspended);
    });

    test('pending: only the under-review screen and shared screens', () {
      final s = _cookIn(VerificationStatus.pending);
      expect(resolveRedirect(s, AppPaths.splash), AppPaths.underReview);
      expect(resolveRedirect(s, AppPaths.cookDashboard), AppPaths.underReview);
      expect(resolveRedirect(s, AppPaths.customerHome), AppPaths.underReview);
      expect(resolveRedirect(s, AppPaths.underReview), isNull);
      expect(resolveRedirect(s, AppPaths.settings), isNull);
    });

    test('rejected: rejection screen and onboarding (to resubmit)', () {
      final s = _cookIn(VerificationStatus.rejected);
      expect(resolveRedirect(s, AppPaths.splash), AppPaths.rejected);
      expect(resolveRedirect(s, AppPaths.cookDashboard), AppPaths.rejected);
      expect(resolveRedirect(s, AppPaths.rejected), isNull);
      expect(resolveRedirect(s, AppPaths.onboardingStep2), isNull);
    });

    test('suspended: only the suspended screen and shared screens', () {
      final s = _cookIn(VerificationStatus.suspended);
      expect(resolveRedirect(s, AppPaths.splash), AppPaths.suspended);
      expect(resolveRedirect(s, AppPaths.myDishes), AppPaths.suspended);
      expect(resolveRedirect(s, AppPaths.onboardingStep1), AppPaths.suspended);
      expect(resolveRedirect(s, AppPaths.suspended), isNull);
      expect(resolveRedirect(s, AppPaths.profile), isNull);
    });

    test('new cook without a kitchen is sent to onboarding', () {
      const s = SessionState.signedIn(_cook);
      expect(resolveRedirect(s, AppPaths.splash), AppPaths.onboardingStep1);
      expect(resolveRedirect(s, AppPaths.cookDashboard), AppPaths.onboardingStep1);
      expect(resolveRedirect(s, AppPaths.onboardingStep1), isNull);
      expect(resolveRedirect(s, AppPaths.onboardingStep3), isNull);
    });

    test('no cook state can open admin routes', () {
      for (final st in VerificationStatus.values) {
        final s = _cookIn(st);
        expect(resolveRedirect(s, AppPaths.adminQueue), isNot(AppPaths.adminQueue), reason: st.name);
        expect(resolveRedirect(s, AppPaths.adminQueue), isNotNull, reason: st.name);
      }
      expect(resolveRedirect(_cookIn(VerificationStatus.verified), AppPaths.adminVendors), AppPaths.cookDashboard);
    });
  });

  group('admin', () {
    test('lands on the application queue', () {
      expect(resolveRedirect(admin, AppPaths.splash), AppPaths.adminQueue);
      expect(resolveRedirect(admin, AppPaths.login), AppPaths.adminQueue);
    });

    test('can open admin and shared routes only', () {
      expect(resolveRedirect(admin, AppPaths.adminVendors), isNull);
      expect(resolveRedirect(admin, AppPaths.adminApplicationReview.replaceFirst(':vendorId', 'x')), isNull);
      expect(resolveRedirect(admin, AppPaths.settings), isNull);
      expect(resolveRedirect(admin, AppPaths.cookDashboard), AppPaths.adminQueue);
      expect(resolveRedirect(admin, AppPaths.customerHome), AppPaths.adminQueue);
    });
  });

  group('route contract', () {
    test('a cook profile path never collides with the cook area', () {
      expect(AppPaths.cookProfile.startsWith('/cook/'), isFalse);
    });
  });

  group('router refresh', () {
    test('ignores profile-only changes but reacts to routing changes', () {
      final source = ValueNotifier<SessionState>(SessionState.signedIn(_cook, vendor: _vendor(VerificationStatus.pending)));
      final refresh = RouteRefresh(source, () => source.value);
      var calls = 0;
      refresh.addListener(() => calls++);

      // Name / language edit: same user, role and kitchen status.
      source.value = SessionState.signedIn(_cook.copyWith(name: 'New', language: 'ar'),
          vendor: _vendor(VerificationStatus.pending));
      expect(calls, 0);

      // Approval changes where the cook belongs.
      source.value = SessionState.signedIn(_cook, vendor: _vendor(VerificationStatus.verified));
      expect(calls, 1);

      // Signing out too.
      source.value = const SessionState.signedOut();
      expect(calls, 2);

      refresh.dispose();
      source.dispose();
    });
  });
}
