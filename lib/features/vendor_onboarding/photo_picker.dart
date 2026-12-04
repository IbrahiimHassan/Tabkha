import 'dart:typed_data';

enum PhotoSource { camera, gallery }

/// Picks one photo from the camera or the gallery. Returns null if cancelled.
abstract class PhotoPicker {
  Future<Uint8List?> pick(PhotoSource source);
}
