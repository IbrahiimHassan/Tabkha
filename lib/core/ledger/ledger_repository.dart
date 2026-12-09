import '../models/ledger_entry.dart';

/// Revenue reads only. Production entries are written by the delivery trigger.
abstract class LedgerRepository {
  Stream<List<LedgerEntry>> watchForVendor(String vendorId);
}
