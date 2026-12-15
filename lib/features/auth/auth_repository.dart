import 'dart:async';

/// Thrown by [AuthRepository]; [code] mirrors FirebaseAuthException codes.
class AuthException implements Exception {
  final String code;
  const AuthException(this.code);
  @override
  String toString() => 'AuthException($code)';
}

abstract class AuthRepository {
  /// Emits the signed-in uid (or null) immediately, then on every change.
  /// Firebase persists the session on mobile, so a relaunch restores it.
  Stream<String?> authStateChanges();

  /// Creates the account and signs in. Returns the new uid.
  Future<String> registerWithEmail(String email, String password);

  /// Returns the uid. Throws [AuthException] (invalid-credential, ...).
  Future<String> signIn(String email, String password);

  Future<void> signOut();

  Future<void> sendPasswordReset(String email, {String lang = 'en'});

  /// Email of the signed-in account, or null when signed out.
  String? get currentEmail;
}

/// In-memory auth for automated tests and `--dart-define=MOCK=true` builds.
class MockAuthRepository implements AuthRepository {
  /// [seeded] pre-creates accounts for the seed users (password: password123).
  MockAuthRepository({bool seeded = false}) {
    if (seeded) {
      _accounts['sara@tabkha.test'] = _Account('cust_1', 'password123');
      _accounts['omar@tabkha.test'] = _Account('cust_2', 'password123');
      _accounts['cook@tabkha.test'] = _Account('cook_verified', 'password123');
      _accounts['pending@tabkha.test'] = _Account('cook_pending', 'password123');
      _accounts['rejected@tabkha.test'] = _Account('cook_rejected', 'password123');
      _accounts['suspended@tabkha.test'] = _Account('cook_suspended', 'password123');
      _accounts['admin@tabkha.test'] = _Account('admin_1', 'password123');
    }
  }

  final Map<String, _Account> _accounts = {};

  @override
  String? get currentEmail {
    for (final e in _accounts.entries) {
      if (e.value.uid == _uid) return e.key;
    }
    return null;
  }
  final _changes = StreamController<String?>.broadcast();
  String? _uid;
  int _n = 0;

  /// Emails a reset link was requested for (for tests).
  final List<String> resetRequests = [];

  String _key(String e) => e.trim().toLowerCase();

  void _set(String? uid) {
    _uid = uid;
    _changes.add(uid);
  }

  @override
  Stream<String?> authStateChanges() {
    late StreamController<String?> c;
    StreamSubscription<String?>? sub;
    c = StreamController<String?>(
      onListen: () {
        c.add(_uid);
        sub = _changes.stream.listen(c.add);
      },
      onCancel: () {
        sub?.cancel();
      },
    );
    return c.stream;
  }

  @override
  Future<String> registerWithEmail(String email, String password) async {
    final k = _key(email);
    if (_accounts.containsKey(k)) throw const AuthException('email-already-in-use');
    final uid = 'uid_${++_n}';
    _accounts[k] = _Account(uid, password);
    _set(uid);
    return uid;
  }

  @override
  Future<String> signIn(String email, String password) async {
    final a = _accounts[_key(email)];
    if (a == null || a.password != password) throw const AuthException('invalid-credential');
    _set(a.uid);
    return a.uid;
  }

  @override
  Future<void> signOut() async => _set(null);

  @override
  Future<void> sendPasswordReset(String email, {String lang = 'en'}) async {
    if (!_accounts.containsKey(_key(email))) {
      throw const AuthException('user-not-found');
    }
    resetRequests.add(_key(email));
  }
}

class _Account {
  final String uid;
  final String password;
  _Account(this.uid, this.password);
}
