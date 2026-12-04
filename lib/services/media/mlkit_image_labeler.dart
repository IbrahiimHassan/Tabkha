import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/snap_speak/image_labeler.dart';

/// Google ML Kit's bundled image-labelling model: runs on the phone, free,
/// no network.
class MlKitImageLabeler implements DishImageLabeler {
  @override
  Future<List<String>> label(Uint8List photo) async {
    File? file;
    ImageLabeler? labeler;
    try {
      final dir = await getTemporaryDirectory();
      file = File('${dir.path}/label_${DateTime.now().microsecondsSinceEpoch}.jpg');
      await file.writeAsBytes(photo, flush: true);
      labeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.6));
      final labels = await labeler
          .processImage(InputImage.fromFilePath(file.path))
          .timeout(const Duration(seconds: 5));
      labels.sort((a, b) => b.confidence.compareTo(a.confidence));
      return labels.take(8).map((l) => l.label).toList();
    } catch (_) {
      return const [];
    } finally {
      try {
        await labeler?.close();
        await file?.delete();
      } catch (_) {}
    }
  }
}
