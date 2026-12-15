import 'dart:typed_data';

/// Where profile photos go (IB-8). The Firebase version uploads to Cloud
/// Storage; the in-memory version is used in mock mode and tests.
abstract class ProfilePhotoStorage {
  /// Uploads [bytes] as [uid]'s profile photo and returns its download URL.
  /// Replaces any earlier photo. Only the owner and admins can read the file
  /// (see storage.rules).
  Future<String> upload(String uid, Uint8List bytes);

  /// Uploads a new photo for one of [uid]'s dishes (`dishes/{uid}/...`) and
  /// returns its download URL. Each call makes a new file, so URLs never clash.
  Future<String> uploadDishPhoto(String uid, Uint8List bytes);
}

class MockProfilePhotoStorage implements ProfilePhotoStorage {
  /// Everything "uploaded", for tests.
  final List<({String uid, int bytes})> uploads = [];

  /// Set to make uploads fail, to test error handling.
  bool failing = false;

  @override
  Future<String> upload(String uid, Uint8List bytes) async {
    if (failing) throw StateError('upload failed');
    uploads.add((uid: uid, bytes: bytes.length));
    return 'mock://users/$uid/profile.jpg';
  }

  /// Dish photos "uploaded", for tests.
  final List<({String uid, int bytes})> dishUploads = [];

  @override
  Future<String> uploadDishPhoto(String uid, Uint8List bytes) async {
    if (failing) throw StateError('upload failed');
    dishUploads.add((uid: uid, bytes: bytes.length));
    return 'mock://dishes/$uid/${dishUploads.length}.jpg';
  }
}
