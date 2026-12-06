import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/users/user_repository.dart';
import '../../core/vendors/vendor_repository.dart';
import 'id_photo_source.dart';
import 'verification_writer.dart';

enum ReviewStatus { loading, ready, notFound, error }

enum IdPhotoState { none, loading, loaded, unavailable }

/// State for one application review (AL-2).
class ApplicationReviewController extends ChangeNotifier {
  ApplicationReviewController({
    required this.vendorId,
    required this.vendors,
    required this.users,
    required this.idPhotos,
    required this.writer,
  });

  final String vendorId;
  final VendorRepository vendors;
  final UserRepository users;
  final IdPhotoSource idPhotos;
  final VerificationWriter writer;

  ReviewStatus status = ReviewStatus.loading;
  Vendor? vendor;
  AppUser? applicant;

  IdPhotoState idState = IdPhotoState.none;
  Uint8List? idBytes;

  /// The ID stays blurred until the admin taps to reveal it.
  bool idRevealed = false;

  /// An approve/reject write is in flight.
  bool saving = false;

  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Only pending applications can be decided here.
  bool get canDecide =>
      vendor?.verificationStatus == VerificationStatus.pending && !saving;

  Future<void> load() async {
    status = ReviewStatus.loading;
    _notify();
    try {
      final v = await vendors.get(vendorId);
      if (_disposed) return;
      if (v == null) {
        status = ReviewStatus.notFound;
        _notify();
        return;
      }
      AppUser? u;
      try {
        u = await users.get(vendorId);
      } catch (_) {
        u = null;
      }
      if (_disposed) return;
      vendor = v;
      applicant = u;
      status = ReviewStatus.ready;
      _notify();
      await _loadId(v);
    } catch (_) {
      if (_disposed) return;
      status = ReviewStatus.error;
      _notify();
    }
  }

  Future<void> _loadId(Vendor v) async {
    final path = v.idPhotoPath;
    if (path == null || path.trim().isEmpty) {
      idState = IdPhotoState.none;
      _notify();
      return;
    }
    idState = IdPhotoState.loading;
    _notify();
    Uint8List? bytes;
    try {
      bytes = await idPhotos.load(path);
    } catch (_) {
      bytes = null;
    }
    if (_disposed) return;
    idBytes = bytes;
    idState = bytes == null || bytes.isEmpty
        ? IdPhotoState.unavailable
        : IdPhotoState.loaded;
    _notify();
  }

  void toggleId() {
    if (idState != IdPhotoState.loaded) return;
    idRevealed = !idRevealed;
    _notify();
  }

  /// Returns true when saved.
  Future<bool> approve() => _decide(() => writer.approve(vendorId));

  /// Returns true when saved. [reason] must not be blank.
  Future<bool> reject(String reason) =>
      _decide(() => writer.reject(vendorId, requireReason(reason)));

  Future<bool> _decide(Future<void> Function() write) async {
    if (!canDecide) return false;
    saving = true;
    _notify();
    try {
      await write();
      return true;
    } catch (_) {
      return false;
    } finally {
      saving = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Handed back to the queue so it can confirm the decision in a snackbar.
class ReviewOutcome {
  const ReviewOutcome({required this.kitchenName, required this.approved});
  final String kitchenName;
  final bool approved;
}
