import '../models/models.dart';

abstract class ReviewRepository {
  Future<Review?> get(String id);
  Stream<List<Review>> watchForVendor(String vendorId);
  Future<List<Review>> listForVendor(String vendorId);
  Future<bool> existsForOrder(String orderId);
  Future<void> create(Review review);
}
