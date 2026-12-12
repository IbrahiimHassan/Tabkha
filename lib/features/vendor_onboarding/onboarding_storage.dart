import 'dart:typed_data';

/// Where onboarding photos go. The Firebase version uploads to Cloud Storage;
/// the in-memory version is used in mock mode and tests.
abstract class OnboardingStorage {
  /// Uploads the private ID photo and returns its storage path.
  /// Only the owner and admins can read this file (see storage.rules).
  Future<String> uploadIdPhoto(String uid, Uint8List bytes);

  /// Uploads public kitchen photo number [index] and returns its download URL.
  Future<String> uploadKitchenPhoto(String uid, int index, Uint8List bytes);
}

class MockOnboardingStorage implements OnboardingStorage {
  /// Paths of everything "uploaded", for tests.
  final List<String> uploaded = [];

  /// Set to make the next uploads fail, to test error handling.
  bool failing = false;

  @override
  Future<String> uploadIdPhoto(String uid, Uint8List bytes) async {
    if (failing) throw StateError('upload failed');
    final path = 'vendors/$uid/private/id.jpg';
    uploaded.add(path);
    return path;
  }

  @override
  Future<String> uploadKitchenPhoto(
    String uid,
    int index,
    Uint8List bytes,
  ) async {
    if (failing) throw StateError('upload failed');
    final path = 'vendors/$uid/public/kitchen_$index.jpg';
    uploaded.add(path);
    return 'mock://$path';
  }
}
