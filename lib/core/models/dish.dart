import 'codec.dart';

/// `dishes` collection (owner: Ibrahim).
/// [vendorVerified] is a deliberate copy of the cook's status (proposal 5.5).
class Dish {
  final String id;
  final String vendorId;
  final bool vendorVerified;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final double price;
  final String? photoUrl;
  final List<String> tags;
  final List<String> allergens;
  final int servings;
  final bool isAvailable;

  const Dish({
    required this.id,
    required this.vendorId,
    this.vendorVerified = false,
    required this.titleAr,
    required this.titleEn,
    this.descAr = '',
    this.descEn = '',
    required this.price,
    this.photoUrl,
    this.tags = const [],
    this.allergens = const [],
    this.servings = 1,
    this.isAvailable = true,
  });

  Dish copyWith({
    bool? vendorVerified,
    String? titleAr,
    String? titleEn,
    String? descAr,
    String? descEn,
    double? price,
    String? photoUrl,
    List<String>? tags,
    List<String>? allergens,
    int? servings,
    bool? isAvailable,
  }) =>
      Dish(
        id: id,
        vendorId: vendorId,
        vendorVerified: vendorVerified ?? this.vendorVerified,
        titleAr: titleAr ?? this.titleAr,
        titleEn: titleEn ?? this.titleEn,
        descAr: descAr ?? this.descAr,
        descEn: descEn ?? this.descEn,
        price: price ?? this.price,
        photoUrl: photoUrl ?? this.photoUrl,
        tags: tags ?? this.tags,
        allergens: allergens ?? this.allergens,
        servings: servings ?? this.servings,
        isAvailable: isAvailable ?? this.isAvailable,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'vendorId': vendorId,
        'vendorVerified': vendorVerified,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'descAr': descAr,
        'descEn': descEn,
        'price': price,
        'photoUrl': photoUrl,
        'tags': tags,
        'allergens': allergens,
        'servings': servings,
        'isAvailable': isAvailable,
      };

  factory Dish.fromMap(Map<String, dynamic> m) => Dish(
        id: m['id'] as String,
        vendorId: m['vendorId'] as String,
        vendorVerified: (m['vendorVerified'] ?? false) as bool,
        titleAr: (m['titleAr'] ?? '') as String,
        titleEn: (m['titleEn'] ?? '') as String,
        descAr: (m['descAr'] ?? '') as String,
        descEn: (m['descEn'] ?? '') as String,
        price: readDouble(m['price']),
        photoUrl: m['photoUrl'] as String?,
        tags: readStrings(m['tags']),
        allergens: readStrings(m['allergens']),
        servings: readInt(m['servings'], 1),
        isAvailable: (m['isAvailable'] ?? true) as bool,
      );
}
