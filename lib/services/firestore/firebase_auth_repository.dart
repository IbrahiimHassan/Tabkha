import 'package:firebase_auth/firebase_auth.dart';

import '../../features/auth/auth_repository.dart';
import '../functions/password_reset_sender.dart';

/// Firebase Auth implementation. The mobile SDK persists the session on
/// disk, so [authStateChanges] restores the user after the app is closed.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository([FirebaseAuth? auth, PasswordResetSender? resetSender])
    : _auth = auth ?? FirebaseAuth.instance,
      _resetSender = resetSender ?? PasswordResetSender();
  final FirebaseAuth _auth;
  final PasswordResetSender _resetSender;

  /// Detach this installation before losing the old user's write permissions.
  Future<void> Function()? beforeSessionChange;
  Future<void> Function(String uid)? restorePushRegistration;

  Future<T> _wrap<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      // A failed account switch leaves the old account signed in.
      final uid = _auth.currentUser?.uid;
      if (uid != null) await restorePushRegistration?.call(uid);
      throw AuthException(e.code);
    }
  }

  @override
  Stream<String?> authStateChanges() =>
      _auth.authStateChanges().map((u) => u?.uid);

  @override
  Future<String> registerWithEmail(String email, String password) =>
      _wrap(() async {
        if (_auth.currentUser != null) await beforeSessionChange?.call();
        final c = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        return c.user!.uid;
      });

  @override
  Future<String> signIn(String email, String password) => _wrap(() async {
    if (_auth.currentUser != null) await beforeSessionChange?.call();
    final c = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return c.user!.uid;
  });

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  Future<void> signOut() async {
    await beforeSessionChange?.call();
    await _auth.signOut();
  }

  @override
  Future<void> sendPasswordReset(String email, {String lang = 'en'}) =>
      _resetSender.send(email, lang: lang);
}
