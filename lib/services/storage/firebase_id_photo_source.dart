import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../../features/admin/id_photo_source.dart';

/// Reads the private ID photo from Cloud Storage (storage.rules: owner or
/// admin). Any failure (missing file, permission, network) returns null.
class FirebaseIdPhotoSource implements IdPhotoSource {
  FirebaseIdPhotoSource([FirebaseStorage? storage])
    : _storage = storage ?? FirebaseStorage.instance;
  final FirebaseStorage _storage;

  /// Uploads are capped at 5 MB by storage.rules.
  static const _maxBytes = 5 * 1024 * 1024;

  @override
  Future<Uint8List?> load(String path) async {
    if (path.trim().isEmpty) return null;
    try {
      return await _storage.ref(path).getData(_maxBytes);
    } catch (_) {
      return null;
    }
  }
}
