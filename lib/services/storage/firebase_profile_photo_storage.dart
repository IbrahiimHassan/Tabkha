import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../../features/profile/profile_photo_storage.dart';

/// Uploads to `users/{uid}/profile.jpg` (see storage.rules: owner and admins
/// can read, only the owner can write images under 5 MB).
class FirebaseProfilePhotoStorage implements ProfilePhotoStorage {
  FirebaseProfilePhotoStorage([
    FirebaseStorage? storage,
    DateTime Function()? now,
  ]) : _storage = storage ?? FirebaseStorage.instance,
       _now = now ?? DateTime.now;
  final FirebaseStorage _storage;
  final DateTime Function() _now;

  @override
  Future<String> upload(String uid, Uint8List bytes) async {
    final ref = _storage.ref('users/$uid/profile.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    // The path is reused, so the URL never changes; a version suffix stops the
    // image cache from showing the previous photo after a change.
    return '$url&v=${_now().millisecondsSinceEpoch}';
  }

  @override
  Future<String> uploadDishPhoto(String uid, Uint8List bytes) async {
    final ref = _storage.ref(
      'dishes/$uid/${_now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}
