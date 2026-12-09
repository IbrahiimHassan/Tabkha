import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/dish.dart';
import '../home_filter.dart';

String formatNumber(AppLocalizations l, num v, [String pattern = '0.#']) =>
    NumberFormat(pattern, l.localeName).format(v);

String dietLabel(AppLocalizations l, String id) => switch (id) {
  'healthy' => l.homeDietHealthy,
  'vegetarian' => l.homeDietVegetarian,
  'vegan' => l.homeDietVegan,
  'spicy' => l.homeDietSpicy,
  'low-carb' => l.homeDietLowCarb,
  'dessert' => l.homeDietDessert,
  _ => id,
};

String allergenLabel(AppLocalizations l, String id) => switch (id) {
  'gluten' => l.homeAllergenGluten,
  'dairy' => l.homeAllergenDairy,
  'nuts' => l.homeAllergenNuts,
  'eggs' => l.homeAllergenEggs,
  'seafood' => l.homeAllergenSeafood,
  'soy' => l.homeAllergenSoy,
  'sesame' => l.homeAllergenSesame,
  _ => id,
};

/// Known tags get a translated label; free-form cook tags are shown as typed.
String tagLabel(AppLocalizations l, String tag) {
  final known = dietLabel(l, tag);
  if (known != tag) return known;
  return tag.isEmpty ? tag : tag[0].toUpperCase() + tag.substring(1);
}

String dishTitle(AppLocalizations l, Dish d) {
  if (l.localeName == 'ar' && d.titleAr.isNotEmpty) return d.titleAr;
  return d.titleEn.isNotEmpty ? d.titleEn : d.titleAr;
}

String priceText(AppLocalizations l, double price) =>
    l.homePrice(formatNumber(l, price, '0.##'));

String distanceText(AppLocalizations l, double km) =>
    l.homeDistanceKm(formatNumber(l, km < 0.1 ? 0.1 : km));

String dietChipLabel(AppLocalizations l, HomeFilters f) =>
    f.diet == null ? l.homeFilterDiet : dietLabel(l, f.diet!);

String allergenChipLabel(AppLocalizations l, HomeFilters f) =>
    switch (f.avoidAllergens.length) {
      0 => l.homeFilterAllergens,
      1 => l.homeAvoidOne(allergenLabel(l, f.avoidAllergens.first)),
      final n => l.homeAvoidMany(n),
    };

/// "40 to 150 EGP", "From 40 EGP", "Up to 150 EGP", or [any].
String priceRangeText(
  AppLocalizations l,
  double? min,
  double? max, {
  required String any,
}) {
  String n(double v) => formatNumber(l, v, '0.##');
  if (min == null && max == null) return any;
  if (min == null) return l.homePriceUpTo(n(max!));
  if (max == null) return l.filtersPriceFrom(n(min));
  return l.filtersPriceBetween(n(min), n(max));
}

String priceChipLabel(AppLocalizations l, HomeFilters f) =>
    priceRangeText(l, f.minPrice, f.maxPrice, any: l.homeFilterPrice);

String ratingChipLabel(AppLocalizations l, HomeFilters f) => f.minRating == null
    ? l.homeFilterRating
    : l.homeRatingAtLeast(formatNumber(l, f.minRating!));

String distanceChipLabel(AppLocalizations l, HomeFilters f) =>
    l.homeDistanceWithin(formatNumber(l, f.maxDistanceKm));
