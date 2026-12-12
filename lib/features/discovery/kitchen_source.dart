import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';
import 'home_filter.dart';

/// One kitchen for the customer-facing Cook Profile. Returns null when the
/// kitchen does not exist or is not verified, so the screen shows "kitchen
/// unavailable" rather than an error.
/// Firestore: `FirestoreKitchenSource` (rules deny unverified kitchens).
abstract class KitchenSource {
  Future<Vendor?> fetch(String vendorId);
}

/// Over any [VendorRepository]: the in-memory one in MOCK mode and tests.
class VendorKitchenSource implements KitchenSource {
  const VendorKitchenSource(this.vendors);
  final VendorRepository vendors;

  @override
  Future<Vendor?> fetch(String vendorId) async {
    final v = await vendors.get(vendorId);
    return v != null && CookFeed.isListable(v) ? v : null;
  }
}
