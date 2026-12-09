import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/services/fcm/push_token_registrar.dart';

class _Device implements PushTokenDevice {
  final events = StreamController<String>.broadcast(sync: true);
  bool allowed = true;
  String? token = 't1';
  Completer<String?>? gate;
  int deleted = 0;
  @override
  Future<bool> requestPermission() async => allowed;
  @override
  Future<String?> getToken() async => gate == null ? token : gate!.future;
  @override
  Stream<String> get refreshes => events.stream;
  @override
  Future<void> deleteToken() async {
    deleted++;
  }
}

class _Store implements PushTokenStore {
  final records = <String, Set<String>>{};
  bool offline = false;
  Completer<void>? removeGate;
  @override
  Future<void> add(String uid, String token) async {
    if (offline) throw StateError('offline');
    records.putIfAbsent(uid, () => {}).add(token);
  }

  @override
  Future<void> remove(String uid, String token) async {
    await removeGate?.future;
    if (offline) throw StateError('offline');
    records[uid]?.remove(token);
  }
}

void main() {
  late _Device device;
  late _Store store;
  late FirebasePushTokenRegistrar registrar;
  setUp(() {
    device = _Device();
    store = _Store();
    registrar = FirebasePushTokenRegistrar(device: device, store: store);
  });
  tearDown(() async {
    registrar.dispose();
    await device.events.close();
  });

  test('permission denial does not register a token or listener', () async {
    device.allowed = false;
    await registrar.register('customer');
    expect(store.records, isEmpty);
    expect(device.events.hasListener, isFalse);
  });
  test(
    'rotation removes the old token and logout detaches before switching users',
    () async {
      await registrar.register('customer');
      device.events.add('t2');
      await Future<void>.delayed(Duration.zero);
      expect(store.records['customer'], {'t2'});
      await registrar.unregister();
      expect(store.records['customer'], isEmpty);
      expect(device.deleted, 1);
      expect(device.events.hasListener, isFalse);
      device.token = 't3';
      await registrar.register('cook');
      expect(store.records['cook'], {'t3'});
      expect(store.records['customer'], isEmpty);
    },
  );
  test('late getToken result cannot write after logout', () async {
    device.gate = Completer<String?>();
    final registration = registrar.register('customer');
    await Future<void>.delayed(Duration.zero);
    await registrar.unregister();
    device.gate!.complete('late-token');
    await registration;
    expect(store.records, isEmpty);
  });
  test(
    'rotation arriving during getToken wins over the older token response',
    () async {
      device.gate = Completer<String?>();
      final registration = registrar.register('customer');
      await Future<void>.delayed(Duration.zero);
      device.events.add('rotated');
      await Future<void>.delayed(Duration.zero);
      device.gate!.complete('old');
      await registration;
      expect(store.records['customer'], {'rotated'});
    },
  );
  test('a new account waits for old-account cleanup without losing its registration', () async {
    await registrar.register('customer');
    store.removeGate = Completer<void>();
    final cleanup = registrar.unregister();
    device.token = 'cook-token';
    final registration = registrar.register('cook');
    store.removeGate!.complete();
    await cleanup;
    await registration;
    expect(store.records['customer'], isEmpty);
    expect(store.records['cook'], {'cook-token'});
  });
  test('refreshes after disposal cannot write and offline cleanup does not block logout', () async {
    await registrar.register('customer');
    registrar.dispose();
    device.events.add('late');
    await Future<void>.delayed(Duration.zero);
    expect(store.records['customer'], {'t1'});
    store.offline = true;
    await registrar.unregister();
    expect(device.deleted, 1);
  });
}
