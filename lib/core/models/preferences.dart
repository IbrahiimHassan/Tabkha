import 'codec.dart';

/// `preferences` collection (owner: Aly). Doc id == uid.
///
/// [preferredTags] personalize For You and sorting only; they never filter.
/// [diet] is the older single choice, kept so existing docs still load.
/// [budgetMin] / [budget] are the per-meal price range (either may be null).
class Preferences {
  final String uid;
  final String? diet;
  final List<String> preferredTags;
  final List<String> avoidAllergens;
  final double? budgetMin;
  final double? budget;
  final double? maxDistance; // km

  const Preferences({
    required this.uid,
    this.diet,
    this.preferredTags = const [],
    this.avoidAllergens = const [],
    this.budgetMin,
    this.budget,
    this.maxDistance,
  });

  Preferences copyWith({
    String? Function()? diet,
    List<String>? preferredTags,
    List<String>? avoidAllergens,
    double? Function()? budgetMin,
    double? Function()? budget,
    double? Function()? maxDistance,
  }) =>
      Preferences(
        uid: uid,
        diet: diet == null ? this.diet : diet(),
        preferredTags: preferredTags ?? this.preferredTags,
        avoidAllergens: avoidAllergens ?? this.avoidAllergens,
        budgetMin: budgetMin == null ? this.budgetMin : budgetMin(),
        budget: budget == null ? this.budget : budget(),
        maxDistance: maxDistance == null ? this.maxDistance : maxDistance(),
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'diet': diet,
        'preferredTags': preferredTags,
        'avoidAllergens': avoidAllergens,
        'budgetMin': budgetMin,
        'budget': budget,
        'maxDistance': maxDistance,
      };

  factory Preferences.fromMap(Map<String, dynamic> m) => Preferences(
        uid: m['uid'] as String,
        diet: m['diet'] as String?,
        preferredTags: readStrings(m['preferredTags']),
        avoidAllergens: readStrings(m['avoidAllergens']),
        budgetMin: (m['budgetMin'] as num?)?.toDouble(),
        budget: (m['budget'] as num?)?.toDouble(),
        maxDistance: (m['maxDistance'] as num?)?.toDouble(),
      );
}
