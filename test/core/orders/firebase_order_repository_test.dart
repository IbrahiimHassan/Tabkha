// Test doubles intentionally implement Firestore's sealed, immutable SDK types.
// ignore_for_file: subtype_of_sealed_class, must_be_immutable

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/orders/mock_order_repository.dart';
import 'package:tabkha/core/orders/order_repository.dart';
import 'package:tabkha/services/firestore/firebase_order_repository.dart';

final created = DateTime.utc(2026, 12, 4, 10);
final updated = created.add(const Duration(minutes: 5));

Order order() => Order(
  id: 'o1',
  customerId: 'customer',
  vendorId: 'cook',
  items: const [],
  subtotal: 100,
  commission: 10,
  total: 115,
  deliveryType: 'delivery',
  status: OrderStatus.placed,
  statusHistory: [
    StatusEntry(status: OrderStatus.placed, at: created, by: 'customer'),
  ],
  createdAt: created,
  updatedAt: created,
);

void main() {
  test(
    'status request serializes statuses and never supplies an actor',
    () async {
      final calls = <(String, Map<String, dynamic>)>[];
      final repo = FirebaseOrderRepository(
        callFunction: (name, data) async {
          calls.add((name, data));
          return {
            'orderId': 'o1',
            'status': 'out_for_delivery',
            'changed': true,
          };
        },
      );
      await repo.updateStatus(
        'o1',
        OrderStatus.outForDelivery,
        expectedStatus: OrderStatus.ready,
        by: 'forged-actor',
      );
      expect(calls, hasLength(1));
      expect(calls.single.$1, 'updateOrderStatus');
      expect(calls.single.$2, {
        'orderId': 'o1',
        'status': 'out_for_delivery',
        'expectedStatus': 'ready',
      });
    },
  );

  test(
    'callable failures reach the caller without a fallback local write',
    () async {
      final failure = FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'The order has changed.',
        details: {'status': 'cancelled'},
      );
      final repo = FirebaseOrderRepository(
        callFunction: (_, _) async => throw failure,
      );
      await expectLater(
        repo.updateStatus(
          'o1',
          OrderStatus.accepted,
          expectedStatus: OrderStatus.placed,
        ),
        throwsA(same(failure)),
      );
    },
  );

  test('Firebase repository rejects direct order creation', () async {
    await expectLater(
      FirebaseOrderRepository().create(order()),
      throwsUnsupportedError,
    );
  });

  test(
    'live snapshots decode Firestore dates and preserve authoritative IDs',
    () async {
      final original = order();
      final accepted = original.copyWith(
        status: OrderStatus.accepted,
        updatedAt: updated,
        statusHistory: [
          ...original.statusHistory,
          StatusEntry(status: OrderStatus.accepted, at: updated, by: 'cook'),
        ],
      );
      final reference = _Document(_Snapshot('o1', original.toMap()));
      final repo = FirebaseOrderRepository(db: _Firestore(reference));
      addTearDown(reference.events.close);
      expect((await repo.get('o1'))!.createdAt.toUtc(), created);

      final watch = expectLater(
        repo.watch('o1'),
        emitsInOrder([
          predicate<Order?>((o) => o?.status == OrderStatus.placed),
          predicate<Order?>(
            (o) =>
                o?.id == 'o1' &&
                o?.status == OrderStatus.accepted &&
                o?.updatedAt.toUtc() == updated &&
                o?.statusHistory.last.at.toUtc() == updated &&
                o?.statusHistory.last.by == 'cook',
          ),
          isNull,
        ]),
      );
      reference.events.add(_Snapshot('o1', original.toMap()));
      reference.events.add(
        _Snapshot('o1', {...accepted.toMap(), 'id': 'wrong'}),
      );
      reference.events.add(_Snapshot('o1', null));
      await watch;
      reference.current = _Snapshot('o1', null);
      expect(await repo.get('o1'), isNull);
    },
  );

  for (final name in ['local', 'mock']) {
    test(
      '$name orders reject stale actions and keep retries idempotent',
      () async {
        final local = LocalOrderRepository();
        final OrderRepository repo = name == 'local'
            ? local
            : MockOrderRepository();
        addTearDown(local.dispose);
        await repo.create(order());
        await repo.updateStatus(
          'o1',
          OrderStatus.accepted,
          expectedStatus: OrderStatus.placed,
          by: 'cook',
        );
        await repo.updateStatus(
          'o1',
          OrderStatus.accepted,
          expectedStatus: OrderStatus.placed,
          by: 'cook',
        );
        expect((await repo.get('o1'))!.statusHistory, hasLength(2));
        await expectLater(
          repo.updateStatus(
            'o1',
            OrderStatus.cancelled,
            expectedStatus: OrderStatus.placed,
            by: 'customer',
          ),
          throwsStateError,
        );
        expect((await repo.get('o1'))!.status, OrderStatus.accepted);
      },
    );
  }
}

// Minimal SDK doubles for the Flutter serialization boundary. Rules, queries
// and real transaction/listener behavior are tested against the emulator.
class _Firestore extends Fake implements FirebaseFirestore {
  _Firestore(this.document);
  final _Document document;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    expect(collectionPath, 'orders');
    return _Collection(document);
  }
}

class _Collection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.document);
  final _Document document;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    expect(path, 'o1');
    return document;
  }
}

class _Document extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Document(this.current);
  _Snapshot current;
  final events =
      StreamController<DocumentSnapshot<Map<String, dynamic>>>.broadcast();

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async => current;

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => events.stream;
}

class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this.id, this.value);
  @override
  final String id;
  final Map<String, dynamic>? value;

  @override
  bool get exists => value != null;

  @override
  Map<String, dynamic>? data() => value;
}
