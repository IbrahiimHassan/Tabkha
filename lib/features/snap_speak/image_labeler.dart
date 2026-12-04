import 'dart:typed_data';

/// On-device image labelling (ML Kit). The labels are only hints added to the
/// AI prompt, so any failure just means "no hints".
abstract class DishImageLabeler {
  /// Returns up to a handful of labels such as "Food", "Rice", "Soup".
  /// Never throws; returns an empty list when labelling is unavailable.
  Future<List<String>> label(Uint8List photo);
}

/// Used in tests and when no labeler is supplied.
class NoImageLabeler implements DishImageLabeler {
  const NoImageLabeler();
  @override
  Future<List<String>> label(Uint8List photo) async => const [];
}
