import 'package:flutter/foundation.dart';

import '../../features/auth/session.dart';
import '../models/enums.dart';
import 'app_routes.dart';

const _authPaths = {AppPaths.login, AppPaths.register, AppPaths.forgotPassword};
const _sharedPaths = {
  AppPaths.profile,
  AppPaths.editProfile,
  AppPaths.settings,
};
const _onboardingPaths = {
  AppPaths.onboardingStep1,
  AppPaths.onboardingLocation,
  AppPaths.onboardingStep2,
  AppPaths.onboardingStep3,
};

const _statusPaths = {
  AppPaths.underReview,
  AppPaths.rejected,
  AppPaths.suspended,
};

bool _isCookArea(String p) => p.startsWith('/cook/');
bool _isAdminArea(String p) => p.startsWith('/admin/');
bool _isCustomerOrderArea(String p) =>
    p == AppPaths.orderHistory || p.startsWith('${AppPaths.orderHistory}/');

/// Where a signed-in user lands by default.
String homePathFor(SessionState s) {
  final user = s.user!;
  switch (user.role) {
    case UserRole.admin:
      return AppPaths.adminQueue;
    case UserRole.customer:
      return AppPaths.customerHome;
    case UserRole.cook:
      final v = s.vendor;
      if (v == null) return AppPaths.onboardingStep1;
      switch (v.verificationStatus) {
        case VerificationStatus.verified:
          return AppPaths.cookDashboard;
        case VerificationStatus.pending:
          return AppPaths.underReview;
        case VerificationStatus.rejected:
          return AppPaths.rejected;
        case VerificationStatus.suspended:
          return AppPaths.suspended;
      }
  }
}

/// go_router redirect: returns the path to send the user to, or null to allow.
String? resolveRedirect(SessionState s, String path) {
  switch (s.status) {
    case SessionStatus.unknown:
      return path == AppPaths.splash ? null : AppPaths.splash;
    case SessionStatus.signedOut:
      return _authPaths.contains(path) ? null : AppPaths.login;
    case SessionStatus.signedIn:
      break;
  }

  final home = homePathFor(s);
  if (path == AppPaths.splash || _authPaths.contains(path)) return home;
  if (_sharedPaths.contains(path)) return null;

  switch (s.user!.role) {
    case UserRole.admin:
      return _isAdminArea(path) ? null : home;
    case UserRole.customer:
      return (_isCookArea(path) || _isAdminArea(path)) ? home : null;
    case UserRole.cook:
      if (_isAdminArea(path) || _isCustomerOrderArea(path)) return home;
      final v = s.vendor;
      if (v == null) return _onboardingPaths.contains(path) ? null : home;
      switch (v.verificationStatus) {
        case VerificationStatus.verified:
          return (_statusPaths.contains(path) ||
                  _onboardingPaths.contains(path))
              ? home
              : null;
        case VerificationStatus.pending:
          return path == AppPaths.underReview ? null : home;
        case VerificationStatus.rejected:
          return (path == AppPaths.rejected || _onboardingPaths.contains(path))
              ? null
              : home;
        case VerificationStatus.suspended:
          return path == AppPaths.suspended ? null : home;
      }
  }
}

/// Tells go_router to re-run its redirects only when the session changes in a
/// way that affects routing (signed in/out, role, kitchen status). Editing a
/// profile or switching language changes the session too, but must not reset
/// the pages the user has open.
class RouteRefresh extends ChangeNotifier {
  RouteRefresh(this._source, this._session) {
    _key = _keyOf(_session());
    _source.addListener(_onChange);
  }

  final Listenable _source;
  final SessionState Function() _session;
  late String _key;

  static String _keyOf(SessionState s) =>
      '${s.status.name}|${s.user?.uid}|${s.user?.role.name}|${s.vendor == null}|${s.vendor?.verificationStatus.name}';

  void _onChange() {
    final next = _keyOf(_session());
    if (next == _key) return;
    _key = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _source.removeListener(_onChange);
    super.dispose();
  }
}
