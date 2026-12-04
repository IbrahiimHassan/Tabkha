import 'package:flutter/services.dart';

String cardDigits(String text) => text
    .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
      final code = match[0]!.codeUnitAt(0);
      return '${code >= 0x06f0 ? code - 0x06f0 : code - 0x0660}';
    })
    .replaceAll(RegExp(r'\D'), '');

bool validCardNumber(String text) {
  final digits = cardDigits(text);
  if (digits.length < 13 || digits.length > 19 || digits.startsWith('0')) {
    return false;
  }
  var total = 0;
  for (var i = 0; i < digits.length; i++) {
    var digit = int.parse(digits[digits.length - 1 - i]);
    if (i.isOdd) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }
    total += digit;
  }
  return total % 10 == 0;
}

bool validCardExpiry(String text, {DateTime? now}) {
  final digits = cardDigits(text);
  if (digits.length != 4) return false;
  final month = int.parse(digits.substring(0, 2));
  final year = 2000 + int.parse(digits.substring(2));
  final today = now ?? DateTime.now();
  return month >= 1 &&
      month <= 12 &&
      (year > today.year || (year == today.year && month >= today.month));
}

int cardCvvLength(String number) =>
    RegExp(r'^3[47]').hasMatch(cardDigits(number)) ? 4 : 3;

class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _format(newValue, expiry: false);
}

class CardExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _format(newValue, expiry: true);
}

TextEditingValue _format(TextEditingValue value, {required bool expiry}) {
  final raw = cardDigits(value.text);
  final limit = expiry ? 4 : 19;
  final digits = raw.substring(0, raw.length.clamp(0, limit));
  final cursor = value.selection.extentOffset.clamp(0, value.text.length);
  final before = cardDigits(value.text.substring(0, cursor)).length;
  final buffer = StringBuffer();
  var offset = 0;
  for (var i = 0; i < digits.length; i++) {
    if ((expiry && i == 2) || (!expiry && i > 0 && i % 4 == 0)) {
      buffer.write(expiry ? '/' : ' ');
    }
    buffer.write(digits[i]);
    if (i < before) offset = buffer.length;
  }
  return TextEditingValue(
    text: buffer.toString(),
    selection: TextSelection.collapsed(offset: offset),
  );
}
