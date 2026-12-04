import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../../features/vendor_onboarding/onboarding_storage.dart';

/// Cloud Storage uploads. Paths match storage.rules:
///   vendors/{uid}/private/id.jpg      owner + admins only
///   vendors/{uid}/public/kitchen_N.jpg  any signed-in user
class FirebaseOnboardingStorage implements OnboardingStorage {
  FirebaseOnboardingStorage([FirebaseStorage? storage])
    : _storage = storage ?? FirebaseStorage.instance;
  final FirebaseStorage _storage;

  static final _jpeg = SettableMetadata(contentType: 'image/jpeg');

  @override
  Future<String> uploadIdPhoto(String uid, Uint8List bytes) async {
    final path = 'vendors/$uid/private/id.jpg';
    await _storage.ref(path).putData(bytes, _jpeg);
    return path;
  }

  @override
  Future<String> uploadKitchenPhoto(
    String uid,
    int index,
    Uint8List bytes,
  ) async {
    final ref = _storage.ref('vendors/$uid/public/kitchen_$index.jpg');
    await ref.putData(bytes, _jpeg);
    return ref.getDownloadURL();
  }
}
