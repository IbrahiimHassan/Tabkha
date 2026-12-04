import '../../core/models/dish.dart';
import '../../core/models/enums.dart';
import '../../core/models/vendor.dart';
import 'cart_state.dart';

/// Development cart whose IDs/prices match tool/seed_test_vendor.cjs in Firebase.
const demoCart = CartState(
  vendor: Vendor(
    uid: 'stitch_om_ahmed',
    kitchenName: 'Om Ahmed',
    bio: '',
    address: 'Maadi, Cairo',
    geo: GeoData(lat: 29.96, lng: 31.26, geohash: 'stq4s'),
    isVerified: true,
    verificationStatus: VerificationStatus.verified,
    dailyCapacity: 1000000,
    cutoffTime: '23:59',
  ),
  items: [
    CartItem(
      dish: Dish(
        id: 'stitch_zucchini',
        vendorId: 'stitch_om_ahmed',
        vendorVerified: true,
        titleEn: 'Stuffed zucchini',
        titleAr: 'كوسة محشي',
        descEn: 'Kousa Mahshi',
        descAr: 'كوسة محشوة بالأرز',
        price: 95,
        photoUrl: 'assets/cart/stuffed_zucchini.jpg',
      ),
      quantity: 1,
    ),
    CartItem(
      dish: Dish(
        id: 'stitch_rice_pudding',
        vendorId: 'stitch_om_ahmed',
        vendorVerified: true,
        titleEn: 'Rice pudding',
        titleAr: 'أرز بلبن',
        descEn: 'Roz Bel Laban',
        descAr: 'أرز بلبن كريمي',
        price: 80,
        allergens: ['dairy', 'nuts'],
        photoUrl: 'assets/cart/rice_pudding.jpg',
      ),
      quantity: 2,
    ),
  ],
  promoCode: 'WELCOME10',
  promoPercent: 10,
);
