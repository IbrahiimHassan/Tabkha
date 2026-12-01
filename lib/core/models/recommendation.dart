import 'codec.dart';

class RankedDish {
  final String dishId;
  final String reason;
  const RankedDish({required this.dishId, required this.reason});

  Map<String, dynamic> toMap() => {'dishId': dishId, 'reason': reason};
  factory RankedDish.fromMap(Map<String, dynamic> m) =>
      RankedDish(dishId: m['dishId'] as String, reason: (m['reason'] ?? '') as String);
}

/// `recommendations` collection (owner: Aly). Doc id == uid.
class Recommendation {
  final String uid;
  final List<RankedDish> ranking;
  final DateTime generatedAt;

  const Recommendation({required this.uid, this.ranking = const [], required this.generatedAt});

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'ranking': ranking.map((e) => e.toMap()).toList(),
        'generatedAt': writeDate(generatedAt),
      };

  factory Recommendation.fromMap(Map<String, dynamic> m) => Recommendation(
        uid: m['uid'] as String,
        ranking: ((m['ranking'] as List?) ?? [])
            .map((e) => RankedDish.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        generatedAt: readDate(m['generatedAt']) ?? DateTime.now(),
      );
}
