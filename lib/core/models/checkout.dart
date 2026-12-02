import 'order.dart';

enum DeliveryMethod { pickup, delivery }

enum CheckoutPaymentMethod { cash, card }

class CheckoutAddress {
  const CheckoutAddress({required this.street, this.details = ''});

  final String street;
  final String details;

  Map<String, dynamic> toMap() => {'street': street, 'details': details};

  factory CheckoutAddress.fromMap(Map<String, dynamic> map) => CheckoutAddress(
    street: map['street'] as String,
    details: (map['details'] ?? '') as String,
  );
}

class CheckoutDraft {
  const CheckoutDraft({
    this.deliveryMethod = DeliveryMethod.delivery,
    this.paymentMethod = CheckoutPaymentMethod.cash,
    this.address,
    this.scheduledFor,
  });

  final DeliveryMethod deliveryMethod;
  final CheckoutPaymentMethod paymentMethod;
  final CheckoutAddress? address;
  final DateTime? scheduledFor;

  Map<String, dynamic> toMap() => {
    'deliveryMethod': deliveryMethod.name,
    'paymentMethod': paymentMethod.name,
    'address': address?.toMap(),
    'scheduledFor': scheduledFor,
  };

  factory CheckoutDraft.fromMap(Map<String, dynamic> map) => CheckoutDraft(
    deliveryMethod: DeliveryMethod.values.byName(
      map['deliveryMethod'] as String,
    ),
    paymentMethod: CheckoutPaymentMethod.values.byName(
      map['paymentMethod'] as String,
    ),
    address: map['address'] == null
        ? null
        : CheckoutAddress.fromMap(
            Map<String, dynamic>.from(map['address'] as Map),
          ),
    scheduledFor: map['scheduledFor'] as DateTime?,
  );
}

/// An estimate for the UI. The future Firebase adapter must return a server quote.
class CheckoutQuote {
  const CheckoutQuote({
    required this.subtotalCents,
    required this.discountCents,
    required this.deliveryFeeCents,
  });

  final int subtotalCents;
  final int discountCents;
  final int deliveryFeeCents;
  int get totalCents => subtotalCents - discountCents + deliveryFeeCents;
  int get commissionCents => (subtotalCents * .10).round();
}

/// Checkout information lives alongside the existing, unchanged Order model.
class CheckoutReceipt {
  const CheckoutReceipt({
    required this.order,
    required this.kitchenName,
    required this.draft,
    required this.quote,
    this.paymentReference,
  });

  final Order order;
  final String kitchenName;
  final CheckoutDraft draft;
  final CheckoutQuote quote;
  final String? paymentReference;

  Map<String, dynamic> detailsToMap() => {
    'kitchenName': kitchenName,
    'draft': draft.toMap(),
    'discountCents': quote.discountCents,
    'deliveryFeeCents': quote.deliveryFeeCents,
    'paymentReference': paymentReference,
  };

  factory CheckoutReceipt.fromOrder(
    Order order,
    Map<String, dynamic> details,
  ) => CheckoutReceipt(
    order: order,
    kitchenName: details['kitchenName'] as String,
    draft: CheckoutDraft.fromMap(
      Map<String, dynamic>.from(details['draft'] as Map),
    ),
    quote: CheckoutQuote(
      subtotalCents: (order.subtotal * 100).round(),
      discountCents: details['discountCents'] as int,
      deliveryFeeCents: details['deliveryFeeCents'] as int,
    ),
    paymentReference: details['paymentReference'] as String?,
  );
}
