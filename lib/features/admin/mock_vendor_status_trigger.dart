import 'dart:async';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';

/// MOCK mode stand-in for Ibrahim's `onVendorStatusChange` Cloud Function
/// (functions/accounts/src/vendorStatus.js). Whenever a vendor's
/// verificationStatus changes (admin approve/reject/suspend, or the cook's
/// resubmit), it makes `vendors.isVerified` and every dish's `vendorVerified`
/// equal to (status == verified), as the function does. Push notifications
/// are not mirrored.
///
/// Never used with Firestore: the real function does this there.
class MockVendorStatusTrigger {
  MockVendorStatusTrigger({required this.vendors, required this.dishes});

  final VendorRepository vendors;
  final DishRepository dishes;
  final List<StreamSubscription<List<Vendor>>> _subs = [];
  Future<void> _queue = Future.value();

  /// Starts listening to every status. Safe to run more than once per change.
  void start() {
    if (_subs.isNotEmpty) return;
    for (final status in VerificationStatus.values) {
      _subs.add(
        vendors.watchByStatus(status).listen((list) {
          for (final v in list) {
            // One at a time, like the function handling one write after another.
            _queue = _queue.then((_) => sync(v.uid)).catchError((Object _) {});
          }
        }),
      );
    }
  }

  /// Brings one vendor and her dishes in line with her status.
  Future<void> sync(String uid) async {
    final v = await vendors.get(uid);
    if (v == null) return;
    final verified = v.verificationStatus == VerificationStatus.verified;
    if (v.isVerified != verified) {
      await vendors.update(v.copyWith(isVerified: verified));
    }
    final hers = await dishes.watchByVendor(uid).first;
    for (final d in hers.where((d) => d.vendorVerified != verified)) {
      // MockDishRepository.update refuses vendorVerified changes (it mirrors
      // the client rules); create() stores by id, standing in for the
      // function's Admin SDK write, which bypasses the rules.
      await dishes.create(d.copyWith(vendorVerified: verified));
    }
  }

  /// Waits until every queued sync has run (tests).
  Future<void> get idle => _queue;

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}
