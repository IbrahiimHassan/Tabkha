import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/ledger/ledger_repository.dart';
import '../../core/models/ledger_entry.dart';

class FirestoreLedgerRepository implements LedgerRepository {
  FirestoreLedgerRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<LedgerEntry>> watchForVendor(String vendorId) => _db
      .collection('ledger')
      .where('vendorId', isEqualTo: vendorId)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map((doc) {
              final entry = LedgerEntry.fromMap(doc.data());
              if (entry.orderId != doc.id) {
                throw const FormatException(
                  'Ledger entry does not match its order.',
                );
              }
              return entry;
            }).toList()..sort((a, b) {
              final date = b.createdAt.compareTo(a.createdAt);
              return date == 0 ? a.orderId.compareTo(b.orderId) : date;
            }),
      );
}
