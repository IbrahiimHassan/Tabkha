import 'dart:typed_data';

/// Loads a cook's private ID photo (`vendors/{uid}/private/...`, readable by
/// the owner and admins only). Returns null when it can't be loaded, so the
/// review screen shows a placeholder rather than an error.
abstract class IdPhotoSource {
  Future<Uint8List?> load(String path);
}

/// MOCK mode and tests: photos by path; anything else is "unavailable".
class MemoryIdPhotoSource implements IdPhotoSource {
  MemoryIdPhotoSource([Map<String, Uint8List>? photos]) : photos = photos ?? {};
  final Map<String, Uint8List> photos;
  final requested = <String>[];

  @override
  Future<Uint8List?> load(String path) async {
    requested.add(path);
    return photos[path];
  }
}
