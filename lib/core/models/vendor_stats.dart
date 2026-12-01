import 'codec.dart';

/// `vendorStats` collection (owner: Aly). Doc id == vendorId.
class VendorStats {
  final String vendorId;
  final double ratingAvg;
  final int ratingCount;
  final String? reviewSummary;
  final DateTime? summaryAt;

  const VendorStats({
    required this.vendorId,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.reviewSummary,
    this.summaryAt,
  });

  Map<String, dynamic> toMap() => {
        'vendorId': vendorId,
        'ratingAvg': ratingAvg,
        'ratingCount': ratingCount,
        'reviewSummary': reviewSummary,
        'summaryAt': writeDate(summaryAt),
      };

  factory VendorStats.fromMap(Map<String, dynamic> m) => VendorStats(
        vendorId: m['vendorId'] as String,
        ratingAvg: readDouble(m['ratingAvg']),
        ratingCount: readInt(m['ratingCount']),
        reviewSummary: m['reviewSummary'] as String?,
        summaryAt: readDate(m['summaryAt']),
      );
}
