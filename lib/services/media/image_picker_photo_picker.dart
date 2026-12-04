import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../../features/vendor_onboarding/photo_picker.dart';

/// Camera / gallery picker. Photos are downscaled and compressed so uploads
/// stay well under the 5 MB limit in storage.rules.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    return file?.readAsBytes();
  }
}
