/// The cook's contact details, shown to the customer once the cook accepts.
class CookContact {
  const CookContact({required this.phone, this.kitchenName = ''});
  final String phone;
  final String kitchenName;

  bool get hasPhone => digits.isNotEmpty;

  /// Only the digits, for building links.
  String get digits => phone.replaceAll(RegExp(r'\D'), '');

  /// `tel:` link that keeps a leading + when there is one.
  Uri get callUri =>
      Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), ''));

  /// wa.me wants the full international number without + or leading zeros.
  /// An Egyptian local number (01xxxxxxxxx) becomes 201xxxxxxxxx.
  Uri get whatsappUri {
    var d = digits;
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('0')) d = '20${d.substring(1)}';
    return Uri.https('wa.me', '/$d');
  }
}

/// Where the app gets a cook's contact for an accepted order.
abstract class OrderContactSource {
  /// Throws when the contact cannot be read (not accepted yet, offline).
  Future<CookContact> contactFor(String orderId);
}

/// Used by the mock app and tests.
class MockOrderContactSource implements OrderContactSource {
  MockOrderContactSource({this.phone = '+20 100 555 1234'});
  final String phone;
  final requested = <String>[];

  @override
  Future<CookContact> contactFor(String orderId) async {
    requested.add(orderId);
    return CookContact(phone: phone, kitchenName: 'Kitchen');
  }
}
