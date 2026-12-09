import 'codec.dart';

/// `insights` collection (owner: Islam). Weekly insight for Premium cooks.
class Insight {
  final String vendorId;
  final DateTime weekOf;
  final String text;
  final Map<String, dynamic> metrics;

  const Insight({
    required this.vendorId,
    required this.weekOf,
    required this.text,
    this.metrics = const {},
  });

  String get id => '${vendorId}_${weekOf.toIso8601String().substring(0, 10)}';
  DateTime get generatedAt =>
      DateTime.tryParse(metrics['generatedAt']?.toString() ?? '') ?? weekOf;

  Map<String, dynamic> toMap() => {
    'vendorId': vendorId,
    'weekOf': writeDate(weekOf),
    'text': text,
    'metrics': metrics,
  };

  factory Insight.fromMap(Map<String, dynamic> m) => Insight(
    vendorId: m['vendorId'] as String,
    weekOf: readDate(m['weekOf']) ?? DateTime.now(),
    text: (m['text'] ?? '') as String,
    metrics: Map<String, dynamic>.from((m['metrics'] as Map?) ?? {}),
  );
}
