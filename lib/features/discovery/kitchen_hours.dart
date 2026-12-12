/// Order cutoff logic for a kitchen's `cutoffTime` ('HH:mm', device local
/// time). Pure Dart.
class KitchenHours {
  KitchenHours._();

  /// Parses 'HH:mm' (24h). Returns null for anything malformed.
  static ({int hour, int minute})? parse(String hhmm) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm.trim());
    if (m == null) return null;
    final hour = int.parse(m.group(1)!);
    final minute = int.parse(m.group(2)!);
    if (hour > 23 || minute > 59) return null;
    return (hour: hour, minute: minute);
  }

  /// Today's cutoff as a local DateTime, or null if [cutoff] is malformed.
  static DateTime? cutoffOn(DateTime now, String cutoff) {
    final t = parse(cutoff);
    if (t == null) return null;
    return DateTime(now.year, now.month, now.day, t.hour, t.minute);
  }

  /// True from the cutoff minute until midnight. A malformed cutoff never
  /// closes the kitchen (the server stays the source of truth).
  static bool isClosedForToday(String cutoff, DateTime now) {
    final at = cutoffOn(now, cutoff);
    return at != null && !now.isBefore(at);
  }
}
