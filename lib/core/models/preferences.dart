import 'codec.dart';

/// `preferences` collection (owner: Aly). Doc id == uid.
class Preferences {
  final String uid;
  final String? diet;
  final List<String> avoidAllergens;
  final double? budget;
  final double? maxDistance; // km

  const Preferences({
    required this.uid,
    this.diet,
    this.avoidAllergens = const [],
    this.budget,
    this.maxDistance,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'diet': diet,
        'avoidAllergens': avoidAllergens,
        'budget': budget,
        'maxDistance': maxDistance,
      };

  factory Preferences.fromMap(Map<String, dynamic> m) => Preferences(
        uid: m['uid'] as String,
        diet: m['diet'] as String?,
        avoidAllergens: readStrings(m['avoidAllergens']),
        budget: (m['budget'] as num?)?.toDouble(),
        maxDistance: (m['maxDistance'] as num?)?.toDouble(),
      );
}
