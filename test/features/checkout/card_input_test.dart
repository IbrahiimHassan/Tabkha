import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/features/checkout/card_input.dart';

void main() {
  test(
    'validates Luhn checksums and accepts Arabic and Persian card digits',
    () {
      expect(validCardNumber('5123 4567 8901 2346'), true);
      expect(validCardNumber('٥١٢٣ ٤٥٦٧ ٨٩٠١ ٢٣٤٦'), true);
      expect(cardDigits('۱۲/۳۰'), '1230');
      for (final value in [
        '',
        '1234',
        '5123456789012345',
        '0000000000000000',
      ]) {
        expect(validCardNumber(value), false);
      }
    },
  );

  test(
    'expiry validation includes the current month but rejects expired cards',
    () {
      final now = DateTime(2026, 12, 4);
      expect(validCardExpiry('12/26', now: now), true);
      expect(validCardExpiry('01/27', now: now), true);
      for (final value in ['11/26', '00/30', '13/30', '1/30', '12/25']) {
        expect(validCardExpiry(value, now: now), false);
      }
      expect(cardCvvLength('378282246310005'), 4);
      expect(cardCvvLength('5123456789012346'), 3);
    },
  );

  test(
    'formatting preserves the insertion position when editing in the middle',
    () {
      final result = CardNumberFormatter().formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '5123456789012346',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      expect(result.text, '5123 4567 8901 2346');
      expect(result.selection.extentOffset, 7);
      final expiry = CardExpiryFormatter().formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '١٢٣٠',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      expect(expiry.text, '12/30');
      expect(expiry.selection.extentOffset, 5);
    },
  );
}
