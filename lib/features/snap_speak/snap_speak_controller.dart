import 'dart:async';

import 'package:flutter/foundation.dart';

import 'draft_storage.dart';
import 'image_labeler.dart';
import 'listing_draft.dart';
import 'listing_service.dart';
import 'voice_recorder.dart';

/// Longest voice note; recording stops by itself at this point.
const kMaxVoiceSeconds = 60;

/// Snap & Speak (IB-11): photo -> voice note or typed text -> AI draft ->
/// review -> publish. Lives above the router so the work survives moving
/// between the two screens, and is saved locally so an unfinished listing
/// survives closing the app.
class SnapSpeakController extends ChangeNotifier {
  SnapSpeakController({
    required ListingService service,
    required VoiceRecorder recorder,
    required SnapDraftStorage storage,
    DishImageLabeler labeler = const NoImageLabeler(),
  }) : _labeler = labeler, // ignore: prefer_initializing_formals
       _service = service, // ignore: prefer_initializing_formals
       _recorder = recorder, // ignore: prefer_initializing_formals
       _storage = storage; // ignore: prefer_initializing_formals

  final ListingService _service;
  final VoiceRecorder _recorder;
  final SnapDraftStorage _storage;
  final DishImageLabeler _labeler;

  String? _uid;
  Uint8List? photo;
  String text = '';
  VoiceClip? voice;
  ListingDraft? draft;
  bool recording = false;
  bool micDenied = false;
  bool generating = false;
  bool publishing = false;

  /// True when the current photo/draft came back from local storage.
  bool restored = false;

  Timer? _limit;
  int _session = 0; // bumps on user change so stale async work is ignored

  bool get hasDraft => draft != null;
  bool get canGenerate =>
      photo != null && (voice != null || text.trim().isNotEmpty) && !recording && !generating;

  /// Binds to the signed-in user: starts fresh, then restores what that user
  /// left unfinished.
  Future<void> setUser(String? uid) async {
    if (uid == _uid) return;
    _uid = uid;
    final session = ++_session;
    _clearState();
    if (uid == null) {
      notifyListeners();
      return;
    }
    final saved = await _storage.load(uid);
    if (session != _session || saved == null) return;
    photo = saved.photo;
    text = saved.text;
    draft = saved.draft;
    restored = true;
    notifyListeners();
  }

  void _clearState() {
    _limit?.cancel();
    if (recording) unawaited(_recorder.cancel());
    photo = null;
    text = '';
    voice = null;
    draft = null;
    recording = false;
    micDenied = false;
    generating = false;
    publishing = false;
    restored = false;
  }

  Future<void> _persist() async {
    final uid = _uid;
    final p = photo;
    if (uid == null) return;
    if (p == null) {
      await _storage.clear(uid);
    } else {
      await _storage.save(uid, SavedSnapDraft(photo: p, text: text, draft: draft));
    }
  }

  // ---- capture ------------------------------------------------------------

  void setPhoto(Uint8List? bytes) {
    photo = bytes;
    // A different photo makes an earlier AI draft meaningless.
    draft = null;
    restored = false;
    notifyListeners();
    unawaited(_persist());
  }

  void setText(String value) {
    text = value;
    notifyListeners();
    unawaited(_persist());
  }

  /// Starts the voice note. If the microphone is not allowed, [micDenied]
  /// turns on and the screen falls back to typed text.
  Future<void> startRecording() async {
    if (recording) return;
    final ok = await _recorder.start();
    if (!ok) {
      micDenied = true;
      notifyListeners();
      return;
    }
    micDenied = false;
    recording = true;
    notifyListeners();
    _limit = Timer(const Duration(seconds: kMaxVoiceSeconds), () => unawaited(stopRecording()));
  }

  Future<void> stopRecording() async {
    if (!recording) return;
    _limit?.cancel();
    recording = false;
    voice = await _recorder.stop();
    notifyListeners();
  }

  void removeVoice() {
    voice = null;
    notifyListeners();
  }

  // ---- generate (IB-10 call) ----------------------------------------------

  /// Asks the server for a draft. Throws [ListingException] on failure; the
  /// photo, voice note and text are kept so the cook can simply retry.
  Future<void> generate() async {
    if (!canGenerate) return;
    generating = true;
    notifyListeners();
    final session = _session;
    try {
      // On-device hints for the prompt; never blocks or fails the request.
      final labels = await _labeler.label(photo!).catchError((_) => <String>[]);
      final result = await _service.generate(photo: photo!, voice: voice, text: text, labels: labels);
      if (session != _session) return;
      draft = result;
      restored = false;
      await _persist();
    } finally {
      if (session == _session) {
        generating = false;
        notifyListeners();
      }
    }
  }

  // ---- review + publish ---------------------------------------------------

  /// Keeps the edited draft (also saved locally, so leaving the review
  /// screen loses nothing).
  void updateDraft(ListingDraft d) {
    draft = d;
    unawaited(_persist());
  }

  /// Publishes the reviewed draft and returns the new dish id.
  Future<String> publish(ListingDraft d) async {
    final p = photo;
    if (p == null || publishing) throw const ListingException('publishFailed');
    publishing = true;
    draft = d;
    notifyListeners();
    final session = _session;
    try {
      final id = await _service.publish(d, photo: p);
      final uid = _uid;
      if (session == _session) {
        _clearState();
        if (uid != null) await _storage.clear(uid);
      }
      return id;
    } finally {
      if (session == _session) {
        publishing = false;
        notifyListeners();
      }
    }
  }

  /// Throws the whole unfinished listing away.
  Future<void> discard() async {
    final uid = _uid;
    _clearState();
    notifyListeners();
    if (uid != null) await _storage.clear(uid);
  }

  @override
  void dispose() {
    _limit?.cancel();
    unawaited(_recorder.dispose());
    super.dispose();
  }
}
