enum OrderStatus {
  placed,
  accepted,
  preparing,
  ready,
  outForDelivery,
  pickedUp,
  delivered,
  rated,
  rejected,
  cancelled;

  /// Firestore string: snake_case, e.g. out_for_delivery.
  String get value => switch (this) {
        OrderStatus.outForDelivery => 'out_for_delivery',
        OrderStatus.pickedUp => 'picked_up',
        _ => name,
      };

  static OrderStatus fromValue(String v) =>
      OrderStatus.values.firstWhere((e) => e.value == v);
}

enum VerificationStatus {
  pending,
  verified,
  rejected,
  suspended;

  String get value => name;
  static VerificationStatus fromValue(String v) =>
      VerificationStatus.values.firstWhere((e) => e.name == v);
}

enum UserRole {
  customer,
  cook,
  admin;

  String get value => name;
  static UserRole fromValue(String v) =>
      UserRole.values.firstWhere((e) => e.name == v);
}
