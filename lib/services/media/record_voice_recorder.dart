import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../features/snap_speak/voice_recorder.dart';

/// Microphone recording with the `record` package: AAC in an .m4a file,
/// small enough to send to the Cloud Function (about 16 KB per second).
class RecordVoiceRecorder implements VoiceRecorder {
  RecordVoiceRecorder([AudioRecorder? recorder])
    : _rec = recorder ?? AudioRecorder();
  final AudioRecorder _rec;

  @override
  Future<bool> start() async {
    try {
      if (!await _rec.hasPermission()) return false;
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/snap_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _rec.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 22050,
          numChannels: 1,
        ),
        path: path,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<VoiceClip?> stop() async {
    final path = await _rec.stop();
    if (path == null) return null;
    final file = File(path);
    try {
      final bytes = await file.readAsBytes();
      return bytes.isEmpty ? null : VoiceClip(bytes);
    } finally {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> cancel() async {
    final path = await _rec.stop();
    if (path != null) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> dispose() => _rec.dispose();
}
