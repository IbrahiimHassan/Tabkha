import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Saves this device's push token on the signed-in user (`users/{uid}
/// .fcmTokens`) so Cloud Functions (e.g. the verification-status trigger) can
/// notify her. Never throws: missing permission or no network just means no
/// pushes.
abstract class PushTokenRegistrar {
  Future<void> register(String uid);
}

/// Used in tests and mock mode.
class NoopPushTokenRegistrar implements PushTokenRegistrar {
  const NoopPushTokenRegistrar();
  @override
  Future<void> register(String uid) async {}
}

class FirebasePushTokenRegistrar implements PushTokenRegistrar {
  FirebasePushTokenRegistrar({FirebaseMessaging? messaging, FirebaseFirestore? db})
    : _messaging = messaging ?? FirebaseMessaging.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  StreamSubscription<String>? _refresh;

  @override
  Future<void> register(String uid) async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await _messaging.getToken();
      if (token != null) await _save(uid, token);
      await _refresh?.cancel();
      _refresh = _messaging.onTokenRefresh.listen((t) => _save(uid, t));
    } catch (_) {
      // Pushes are a nice-to-have; never block sign-in on them.
    }
  }

  Future<void> _save(String uid, String token) async {
    try {
      await _db.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayUnion([token]),
      });
    } catch (_) {}
  }
}
