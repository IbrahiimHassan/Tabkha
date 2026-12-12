import 'dart:typed_data';

/// A finished voice note.
class VoiceClip {
  const VoiceClip(this.bytes, {this.mime = 'audio/mp4'});
  final Uint8List bytes;
  final String mime;
}

/// Records the cook describing her dish. Kept behind an interface so tests
/// never touch the microphone.
abstract class VoiceRecorder {
  /// Starts recording. Returns false if the microphone permission is denied
  /// (the UI then offers typed text instead).
  Future<bool> start();

  /// Stops and returns the clip, or null if nothing was recorded.
  Future<VoiceClip?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();

  Future<void> dispose();
}
