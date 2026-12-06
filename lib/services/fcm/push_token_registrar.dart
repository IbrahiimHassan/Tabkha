import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

abstract class PushTokenRegistrar {
  Future<void> register(String uid);
  Future<void> unregister();
  void dispose();
}

/// Used in tests and mock mode.
class NoopPushTokenRegistrar implements PushTokenRegistrar {
  const NoopPushTokenRegistrar();
  @override
  Future<void> register(String uid) async {}
  @override
  Future<void> unregister() async {}
  @override
  void dispose() {}
}

/// Ports for testing permissions, token rotation and account changes.
abstract class PushTokenDevice {
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get refreshes;
  Future<void> deleteToken();
}

abstract class PushTokenStore {
  Future<void> add(String uid, String token);
  Future<void> remove(String uid, String token);
}

class FirebasePushTokenRegistrar implements PushTokenRegistrar {
  FirebasePushTokenRegistrar({
    FirebaseMessaging? messaging,
    FirebaseFirestore? db,
    PushTokenDevice? device,
    PushTokenStore? store,
  }) : _device =
           device ?? _FirebaseDevice(messaging ?? FirebaseMessaging.instance),
       _store = store ?? _FirestoreTokens(db ?? FirebaseFirestore.instance);

  final PushTokenDevice _device;
  final PushTokenStore _store;
  StreamSubscription<String>? _refresh;
  String? _uid;
  String? _token;
  int _generation = 0;
  int _tokenVersion = 0;
  bool _disposed = false;
  Future<void> _saving = Future.value();
  Future<void> _cleanup = Future.value();

  bool _current(String uid, int generation) =>
      !_disposed && _uid == uid && _generation == generation;

  @override
  Future<void> register(String uid) async {
    if (_disposed || (_uid == uid && _refresh != null)) return;
    final generation = ++_generation;
    _uid = uid;
    await _cleanup;
    if (!_current(uid, generation)) return;
    await _refresh?.cancel();
    _refresh = null;
    try {
      if (!await _device.requestPermission() || !_current(uid, generation)) {
        return;
      }
      final version = _tokenVersion;
      _refresh = _device.refreshes.listen((token) {
        ++_tokenVersion;
        unawaited(_save(uid, token, generation));
      });
      final token = await _device.getToken();
      if (token != null &&
          _current(uid, generation) &&
          version == _tokenVersion) {
        await _save(uid, token, generation);
      }
    } catch (_) {
      // Permission or network failures must not block authentication.
    }
  }

  Future<void> _save(String uid, String token, int generation) {
    _saving = _saving.then((_) async {
      if (!_current(uid, generation)) return;
      final previous = _token;
      _token = token;
      if (previous != null && previous != token) {
        await _bestEffort(() => _store.remove(uid, previous));
      }
      if (_current(uid, generation)) {
        await _bestEffort(() => _store.add(uid, token));
      }
    });
    return _saving;
  }

  @override
  Future<void> unregister() async {
    final uid = _uid;
    final token = _token;
    final refresh = _refresh;
    final generation = ++_generation;
    _uid = null;
    _token = null;
    _refresh = null;
    _cleanup = _cleanup.then((_) async {
      await refresh?.cancel();
      // Complete an in-flight write while old authentication still exists.
      await _bestEffort(() => _saving);
      if (uid != null && token != null) {
        await _bestEffort(() => _store.remove(uid, token));
      }
      // A queued new registration must not have its installation token deleted.
      if (uid != null && generation == _generation && _uid == null) {
        await _bestEffort(_device.deleteToken);
      }
    });
    await _cleanup;
  }

  Future<void> _bestEffort(Future<void> Function() operation) async {
    try {
      await operation().timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    unawaited(_refresh?.cancel());
  }
}

class _FirebaseDevice implements PushTokenDevice {
  _FirebaseDevice(this.messaging);
  final FirebaseMessaging messaging;
  @override
  Future<bool> requestPermission() async =>
      (await messaging.requestPermission()).authorizationStatus !=
      AuthorizationStatus.denied;
  @override
  Future<String?> getToken() => messaging.getToken();
  @override
  Stream<String> get refreshes => messaging.onTokenRefresh;
  @override
  Future<void> deleteToken() => messaging.deleteToken();
}

class _FirestoreTokens implements PushTokenStore {
  _FirestoreTokens(this.db);
  final FirebaseFirestore db;
  @override
  Future<void> add(String uid, String token) =>
      db.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayUnion([token]),
      });
  @override
  Future<void> remove(String uid, String token) =>
      db.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayRemove([token]),
      });
}
