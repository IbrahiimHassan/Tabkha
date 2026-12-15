import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/users/user_repository.dart';
import '../../core/vendors/vendor_repository.dart';
import 'auth_repository.dart';
import 'registration_service.dart';
import 'session.dart';

/// Holds the signed-in session (restored automatically on app start) and
/// exposes register / login / logout / password reset to the UI.
class AuthController extends ChangeNotifier {
  /// [minSplash] keeps the splash screen visible for at least that long.
  AuthController(this._auth, this._users, this._vendors, {Duration minSplash = Duration.zero})
      : _registration = RegistrationService(_auth, _users),
        _splashDone = minSplash == Duration.zero {
    if (!_splashDone) {
      _splashTimer = Timer(minSplash, () {
        _splashDone = true;
        notifyListeners();
      });
    }
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final AuthRepository _auth;
  final UserRepository _users;
  final VendorRepository _vendors;
  final RegistrationService _registration;

  StreamSubscription<String?>? _authSub;
  StreamSubscription<Vendor?>? _vendorSub;
  Timer? _splashTimer;
  bool _splashDone;
  SessionState _session = const SessionState.unknown();
  bool _busy = false; // ignore auth events while register/login are mid-flight
  int _loadGeneration = 0;
  bool _disposed = false;
  Completer<void>? _vendorFirst;

  SessionState get session => _splashDone ? _session : const SessionState.unknown();

  void _set(SessionState s) {
    _session = s;
    notifyListeners();
  }

  Future<void> _onAuthChanged(String? uid) async {
    if (_busy) return;
    await _load(uid);
  }

  Future<void> _load(String? uid) async {
    if (_disposed) return;
    final generation = ++_loadGeneration;
    if (_vendorFirst case final first? when !first.isCompleted) first.complete();
    // Not awaited: cancelling a stream subscription can take a full event-loop turn.
    unawaited(_vendorSub?.cancel());
    _vendorSub = null;
    if (uid == null) return _set(const SessionState.signedOut());

    final user = await _users.get(uid);
    if (_disposed || generation != _loadGeneration) return;
    if (user == null) {
      // Auth account without a profile document: treat as signed out.
      return _set(const SessionState.signedOut());
    }
    if (user.role != UserRole.cook) return _set(SessionState.signedIn(user));

    final first = Completer<void>();
    _vendorFirst = first;
    _vendorSub = _vendors.watch(uid).listen((v) {
      if (!first.isCompleted) first.complete();
      if (_disposed || generation != _loadGeneration) return;
      final profile = _session.user?.uid == uid ? _session.user! : user;
      _set(SessionState.signedIn(profile, vendor: v));
    });
    await first.future;
  }

  Future<AppUser> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required UserRole? role,
    String language = 'en',
  }) async {
    _busy = true;
    try {
      final user = await _registration.register(
        email: email,
        password: password,
        name: name,
        phone: phone,
        role: role,
        language: language,
      );
      await _load(user.uid);
      return user;
    } finally {
      _busy = false;
    }
  }

  /// Throws [AuthException] on bad credentials.
  Future<void> login(String email, String password) async {
    _busy = true;
    try {
      final uid = await _auth.signIn(email.trim(), password);
      await _load(uid);
    } finally {
      _busy = false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    await _load(null);
  }

  /// Saves the preferred language on the signed-in user's profile.
  Future<void> updateLanguage(String code) async {
    final user = _session.user;
    if (user == null || user.language == code) return;
    final updated = user.copyWith(language: code);
    await _users.update(updated);
    _set(SessionState.signedIn(updated, vendor: _session.vendor));
  }

  /// Email of the signed-in account (read-only; it is not stored in Firestore).
  String? get email => _auth.currentEmail;

  /// Saves name, phone and language on the signed-in user's profile (IB-8).
  /// Role and isAdmin are never touched. Throws if the write fails; the session
  /// only changes after the write succeeds.
  ///
  /// [photoUrl] sets a new profile photo; [clearPhoto] removes the current one.
  Future<void> updateProfile({
    required String name,
    required String phone,
    String? language,
    String? photoUrl,
    bool clearPhoto = false,
  }) async {
    final user = _session.user;
    if (user == null) throw StateError('not signed in');
    final updated = user.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      language: language,
      photoUrl: photoUrl,
      clearPhoto: clearPhoto,
    );
    await _users.update(updated);
    _set(SessionState.signedIn(updated, vendor: _session.vendor));
  }

  Future<void> sendPasswordReset(String email, {String lang = 'en'}) =>
      _auth.sendPasswordReset(email.trim(), lang: lang);

  @override
  void dispose() {
    _disposed = true;
    ++_loadGeneration;
    if (_vendorFirst case final first? when !first.isCompleted) first.complete();
    _splashTimer?.cancel();
    _authSub?.cancel();
    _vendorSub?.cancel();
    super.dispose();
  }
}
