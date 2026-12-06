import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/features/discovery/kitchen_hours.dart';

void main() {
  final day = DateTime(2026, 12, 5);
  DateTime at(int h, int m, [int s = 0]) =>
      DateTime(day.year, day.month, day.day, h, m, s);

  group('parse', () {
    test('reads HH:mm and H:mm', () {
      expect(KitchenHours.parse('18:00'), (hour: 18, minute: 0));
      expect(KitchenHours.parse('9:05'), (hour: 9, minute: 5));
      expect(KitchenHours.parse(' 00:00 '), (hour: 0, minute: 0));
    });

    test('rejects malformed values', () {
      for (final bad in [
        '',
        '24:00',
        '12:60',
        '6pm',
        '12:5',
        '12-00',
        '1:2:3',
      ]) {
        expect(KitchenHours.parse(bad), isNull, reason: bad);
      }
    });
  });

  group('isClosedForToday', () {
    test(
      'open before the cutoff, closed from the cutoff minute to midnight',
      () {
        expect(KitchenHours.isClosedForToday('17:00', at(16, 59, 59)), isFalse);
        expect(KitchenHours.isClosedForToday('17:00', at(17, 0)), isTrue);
        expect(KitchenHours.isClosedForToday('17:00', at(23, 59)), isTrue);
      },
    );

    test('opens again after midnight', () {
      expect(
        KitchenHours.isClosedForToday('17:00', DateTime(2026, 12, 6, 0, 1)),
        isFalse,
      );
    });

    test('a malformed cutoff never closes the kitchen', () {
      expect(KitchenHours.isClosedForToday('soon', at(23, 0)), isFalse);
    });

    test('cutoffOn is today at the cutoff time', () {
      expect(KitchenHours.cutoffOn(at(8, 0), '18:30'), at(18, 30));
      expect(KitchenHours.cutoffOn(at(8, 0), 'x'), isNull);
    });
  });
}
