import '../../core/models/codec.dart';

/// An AI-generated (or restored) dish listing the cook is still reviewing.
/// Not a [Dish]: it has no id or owner until it is published.
class ListingDraft {
  const ListingDraft({
    this.titleEn = '',
    this.titleAr = '',
    this.descEn = '',
    this.descAr = '',
    this.price = 0,
    this.servings = 1,
    this.tags = const [],
    this.allergens = const [],
  });

  final String titleEn;
  final String titleAr;
  final String descEn;
  final String descAr;
  final double price;
  final int servings;
  final List<String> tags;
  final List<String> allergens;

  ListingDraft copyWith({
    String? titleEn,
    String? titleAr,
    String? descEn,
    String? descAr,
    double? price,
    int? servings,
    List<String>? tags,
    List<String>? allergens,
  }) => ListingDraft(
    titleEn: titleEn ?? this.titleEn,
    titleAr: titleAr ?? this.titleAr,
    descEn: descEn ?? this.descEn,
    descAr: descAr ?? this.descAr,
    price: price ?? this.price,
    servings: servings ?? this.servings,
    tags: tags ?? this.tags,
    allergens: allergens ?? this.allergens,
  );

  Map<String, dynamic> toMap() => {
    'titleEn': titleEn,
    'titleAr': titleAr,
    'descEn': descEn,
    'descAr': descAr,
    'price': price,
    'servings': servings,
    'tags': tags,
    'allergens': allergens,
  };

  factory ListingDraft.fromMap(Map<dynamic, dynamic> m) => ListingDraft(
    titleEn: (m['titleEn'] ?? '') as String,
    titleAr: (m['titleAr'] ?? '') as String,
    descEn: (m['descEn'] ?? '') as String,
    descAr: (m['descAr'] ?? '') as String,
    price: readDouble(m['price']),
    servings: readInt(m['servings'], 1),
    tags: readStrings(m['tags']),
    allergens: readStrings(m['allergens']),
  );
}
