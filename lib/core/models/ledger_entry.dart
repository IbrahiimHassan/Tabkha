import 'codec.dart';

/// Immutable revenue recognized by the server when an order is delivered.
/// Amounts are EGP; [createdAt] is the recorded delivery time.
class LedgerEntry {
  const LedgerEntry({
    required this.orderId,
    required this.vendorId,
    required this.gross,
    required this.commission,
    required this.net,
    required this.createdAt,
  });

  final String orderId;
  final String vendorId;
  final double gross;
  final double commission;
  final double net;
  final DateTime createdAt;

  factory LedgerEntry.fromMap(Map<String, dynamic> data) {
    final date = readDate(data['createdAt']);
    final gross = data['gross'];
    final commission = data['commission'];
    final net = data['net'];
    if (date == null ||
        data['orderId'] is! String ||
        (data['orderId'] as String).isEmpty ||
        data['vendorId'] is! String ||
        (data['vendorId'] as String).isEmpty ||
        gross is! num ||
        commission is! num ||
        net is! num ||
        !gross.isFinite ||
        !commission.isFinite ||
        !net.isFinite ||
        gross < 0 ||
        commission < 0 ||
        net < 0 ||
        (gross * 100).round() - (commission * 100).round() !=
            (net * 100).round()) {
      throw const FormatException('Invalid delivered-order ledger entry.');
    }
    return LedgerEntry(
      orderId: data['orderId'] as String,
      vendorId: data['vendorId'] as String,
      gross: gross.toDouble(),
      commission: commission.toDouble(),
      net: net.toDouble(),
      createdAt: date,
    );
  }
}
