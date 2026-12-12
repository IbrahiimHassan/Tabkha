import 'dart:typed_data';

import 'package:hive/hive.dart';

import 'listing_draft.dart';

/// What is kept when a cook leaves Snap & Speak before publishing.
class SavedSnapDraft {
  const SavedSnapDraft({required this.photo, this.text = '', this.draft});
  final Uint8List photo;
  final String text;
  final ListingDraft? draft;
}

/// Local storage for the unfinished listing (one per signed-in cook).
abstract class SnapDraftStorage {
  Future<SavedSnapDraft?> load(String uid);
  Future<void> save(String uid, SavedSnapDraft draft);
  Future<void> clear(String uid);
}

class MemorySnapDraftStorage implements SnapDraftStorage {
  final Map<String, SavedSnapDraft> _items = {};

  @override
  Future<SavedSnapDraft?> load(String uid) async => _items[uid];
  @override
  Future<void> save(String uid, SavedSnapDraft draft) async => _items[uid] = draft;
  @override
  Future<void> clear(String uid) async => _items.remove(uid);
}

/// Hive-backed drafts, so they survive closing the app.
class HiveSnapDraftStorage implements SnapDraftStorage {
  HiveSnapDraftStorage(this._box);
  final Box<dynamic> _box;

  @override
  Future<SavedSnapDraft?> load(String uid) async {
    try {
      final m = _box.get(uid);
      if (m is! Map || m['photo'] is! Uint8List) return null;
      return SavedSnapDraft(
        photo: m['photo'] as Uint8List,
        text: (m['text'] ?? '') as String,
        draft: m['draft'] is Map ? ListingDraft.fromMap(m['draft'] as Map) : null,
      );
    } catch (_) {
      return null; // a corrupt draft is not worth crashing for
    }
  }

  @override
  Future<void> save(String uid, SavedSnapDraft d) => _box.put(uid, {
    'photo': d.photo,
    'text': d.text,
    'draft': d.draft?.toMap(),
  });

  @override
  Future<void> clear(String uid) => _box.delete(uid);
}
