import 'package:cloud_functions/cloud_functions.dart';

import '../../features/auth/auth_repository.dart';

/// Asks the `sendPasswordResetEmail` Cloud Function to email a reset link.
///
/// The function checks the account exists, builds a link to the Tabkha reset
/// page and sends our own branded email, instead of Firebase's default one.
class PasswordResetSender {
  PasswordResetSender({Future<void> Function(String email, String lang)? call})
    : _call = call ?? _callFunction;

  final Future<void> Function(String email, String lang) _call;

  static Future<void> _callFunction(String email, String lang) async {
    final fn = FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('sendPasswordResetEmail');
    await fn.call<Object?>({'email': email, 'lang': lang});
  }

  /// Throws [AuthException] with a Firebase-style code the UI already maps.
  Future<void> send(String email, {String lang = 'en'}) async {
    try {
      await _call(email, lang);
    } on FirebaseFunctionsException catch (e) {
      throw AuthException(switch (e.code) {
        'not-found' => 'user-not-found',
        'invalid-argument' => 'invalid-email',
        'resource-exhausted' => 'too-many-requests',
        'unavailable' || 'deadline-exceeded' => 'network-request-failed',
        _ => 'unknown',
      });
    }
  }
}
