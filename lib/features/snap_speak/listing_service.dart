import 'dart:typed_data';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import 'listing_draft.dart';
import 'voice_recorder.dart';

/// Thrown by [ListingService]; [key] is localized by the UI.
/// Keys: dailyLimit, notVerified, generateFailed, publishFailed.
class ListingException implements Exception {
  const ListingException(this.key);
  final String key;
  @override
  String toString() => 'ListingException($key)';
}

/// Snap & Speak backend: turns a photo + voice note (or typed text) into a
/// draft (IB-10) and publishes the reviewed draft as a dish.
abstract class ListingService {
  Future<ListingDraft> generate({
    required Uint8List photo,
    VoiceClip? voice,
    String text = '',
    List<String> labels = const [],
  });

  /// Publishes the draft and returns the new dish id. The server sets the
  /// owner and the vendorVerified copy; clients cannot create dishes directly.
  Future<String> publish(ListingDraft draft, {required Uint8List photo});
}

/// In-memory stand-in for mock mode and tests.
class MockListingService implements ListingService {
  MockListingService(this._dishes, {required this.uid});
  final DishRepository _dishes;
  final String Function() uid;

  /// What [generate] returns; tests can replace it.
  ListingDraft draft = const ListingDraft(
    titleEn: 'Stuffed Vine Leaves',
    titleAr: 'محشي ورق عنب',
    descEn: 'Vine leaves stuffed with rice and herbs.',
    descAr: 'ورق عنب محشي بالأرز والأعشاب.',
    price: 120,
    servings: 4,
    tags: ['traditional'],
    allergens: [],
  );

  /// Set to make the next call fail with this key, to test error handling.
  String? failGenerateWith;
  String? failPublishWith;

  /// When set, [generate] waits for it (tests use this to see the "generating"
  /// state).
  Future<void>? gate;

  final List<({Uint8List photo, VoiceClip? voice, String text, List<String> labels})> generateCalls = [];
  int _next = 0;

  @override
  Future<ListingDraft> generate({
    required Uint8List photo,
    VoiceClip? voice,
    String text = '',
    List<String> labels = const [],
  }) async {
    generateCalls.add((photo: photo, voice: voice, text: text, labels: labels));
    if (gate != null) await gate;
    if (failGenerateWith != null) throw ListingException(failGenerateWith!);
    return draft;
  }

  @override
  Future<String> publish(ListingDraft d, {required Uint8List photo}) async {
    if (failPublishWith != null) throw ListingException(failPublishWith!);
    final id = 'ai_dish_${++_next}';
    await _dishes.create(
      Dish(
        id: id,
        vendorId: uid(),
        vendorVerified: true,
        titleAr: d.titleAr,
        titleEn: d.titleEn,
        descAr: d.descAr,
        descEn: d.descEn,
        price: d.price,
        photoUrl: 'mock://dishes/${uid()}/$id.jpg',
        tags: d.tags,
        allergens: d.allergens,
        servings: d.servings,
      ),
    );
    return id;
  }
}
