import 'models/models.dart';

/// In-memory seed data for mock repositories.
class SeedData {
  SeedData._();

  static const verifiedCookId = 'cook_verified';
  static const pendingCookId = 'cook_pending';
  static const customer1Id = 'cust_1';
  static const customer2Id = 'cust_2';
  static const rejectedCookId = 'cook_rejected';
  static const suspendedCookId = 'cook_suspended';
  static const adminId = 'admin_1';

  static final users = <AppUser>[
    const AppUser(
      uid: verifiedCookId,
      role: UserRole.cook,
      name: 'Umm Karim',
      phone: '+201000000001',
    ),
    const AppUser(
      uid: pendingCookId,
      role: UserRole.cook,
      name: 'Hanan Said',
      phone: '+201000000002',
    ),
    const AppUser(
      uid: rejectedCookId,
      role: UserRole.cook,
      name: 'Mona Fathy',
      phone: '+201000000006',
    ),
    const AppUser(
      uid: suspendedCookId,
      role: UserRole.cook,
      name: 'Salwa Adel',
      phone: '+201000000007',
    ),
    const AppUser(
      uid: customer1Id,
      role: UserRole.customer,
      name: 'Sara Ali',
      phone: '+201000000003',
    ),
    const AppUser(
      uid: customer2Id,
      role: UserRole.customer,
      name: 'Omar Nabil',
      phone: '+201000000004',
      language: 'ar',
    ),
    const AppUser(
      uid: adminId,
      role: UserRole.admin,
      name: 'Admin',
      phone: '+201000000005',
      isAdmin: true,
    ),
  ];

  static final vendors = <Vendor>[
    const Vendor(
      uid: verifiedCookId,
      kitchenName: "Umm Karim's Kitchen",
      bio: 'Home-style Egyptian meals.',
      address: 'Maadi, Cairo',
      geo: GeoData(lat: 29.9602, lng: 31.2569, geohash: 'stq4s'),
      verificationStatus: VerificationStatus.verified,
      isVerified: true,
      dailyCapacity: 15,
      cutoffTime: '17:00',
    ),
    const Vendor(
      uid: pendingCookId,
      kitchenName: 'Hanan Homemade',
      bio: 'Pastries and stuffed vegetables.',
      address: 'Nasr City, Cairo',
      geo: GeoData(lat: 30.0626, lng: 31.3300, geohash: 'stq9h'),
    ),
    const Vendor(
      uid: rejectedCookId,
      kitchenName: "Mona's Table",
      bio: 'Grandma recipes.',
      address: 'Heliopolis, Cairo',
      geo: GeoData(lat: 30.0910, lng: 31.3220, geohash: 'stq9k'),
      verificationStatus: VerificationStatus.rejected,
      rejectionReason:
          'The ID photo is blurry. Please upload a clear photo of your ID.',
    ),
    const Vendor(
      uid: suspendedCookId,
      kitchenName: "Salwa's Kitchen",
      bio: 'Daily lunch boxes.',
      address: 'Zamalek, Cairo',
      geo: GeoData(lat: 30.0626, lng: 31.2197, geohash: 'stq4y'),
      verificationStatus: VerificationStatus.suspended,
    ),
  ];

  static final dishes = <Dish>[
    const Dish(
      id: 'dish_1',
      vendorId: verifiedCookId,
      vendorVerified: true,
      titleAr: 'محشي كرنب',
      titleEn: 'Stuffed Cabbage',
      descAr: 'محشي كرنب بيتي',
      descEn: 'Homemade stuffed cabbage rolls.',
      price: 90,
      tags: ['traditional', 'vegetarian'],
      allergens: [],
      servings: 2,
    ),
    const Dish(
      id: 'dish_2',
      vendorId: verifiedCookId,
      vendorVerified: true,
      titleAr: 'ملوخية بالأرانب',
      titleEn: 'Molokhia with Rabbit',
      descEn: 'Molokhia served with rice.',
      price: 140,
      tags: ['traditional'],
      allergens: [],
      servings: 3,
    ),
    const Dish(
      id: 'dish_3',
      vendorId: verifiedCookId,
      vendorVerified: true,
      titleAr: 'كشري',
      titleEn: 'Koshari',
      descEn: 'Classic koshari.',
      price: 45,
      tags: ['vegan', 'budget'],
      allergens: ['gluten'],
      servings: 1,
    ),
    const Dish(
      id: 'dish_4',
      vendorId: verifiedCookId,
      vendorVerified: true,
      titleAr: 'بسبوسة',
      titleEn: 'Basbousa',
      descEn: 'Semolina dessert.',
      price: 60,
      tags: ['dessert'],
      allergens: ['gluten', 'dairy', 'nuts'],
      servings: 4,
      isAvailable: false,
    ),
    const Dish(
      id: 'dish_5',
      vendorId: pendingCookId,
      vendorVerified: false,
      titleAr: 'فطير مشلتت',
      titleEn: 'Feteer Meshaltet',
      descEn: 'Layered flaky pastry.',
      price: 80,
      tags: ['pastry'],
      allergens: ['gluten', 'dairy'],
      servings: 2,
    ),
  ];

  static final orders = <Order>[
    Order(
      id: 'order_1',
      customerId: customer1Id,
      vendorId: verifiedCookId,
      items: const [
        OrderItem(
          dishId: 'dish_1',
          name: 'Stuffed Cabbage',
          price: 90,
          quantity: 2,
        ),
      ],
      subtotal: 180,
      commission: 18,
      total: 180,
      status: OrderStatus.placed,
      statusHistory: [
        StatusEntry(
          status: OrderStatus.placed,
          at: DateTime(2026, 12, 1, 12, 0),
          by: customer1Id,
        ),
      ],
      createdAt: DateTime(2026, 12, 1, 12, 0),
      updatedAt: DateTime(2026, 12, 1, 12, 0),
    ),
    Order(
      id: 'order_2',
      customerId: customer2Id,
      vendorId: verifiedCookId,
      items: const [
        OrderItem(dishId: 'dish_3', name: 'Koshari', price: 45, quantity: 1),
      ],
      subtotal: 45,
      commission: 4.5,
      total: 45,
      paymentMethod: 'card',
      deliveryType: 'delivery',
      status: OrderStatus.preparing,
      statusHistory: [
        StatusEntry(
          status: OrderStatus.placed,
          at: DateTime(2026, 11, 30, 13, 0),
          by: customer2Id,
        ),
        StatusEntry(
          status: OrderStatus.accepted,
          at: DateTime(2026, 11, 30, 13, 5),
          by: verifiedCookId,
        ),
        StatusEntry(
          status: OrderStatus.preparing,
          at: DateTime(2026, 11, 30, 13, 10),
          by: verifiedCookId,
        ),
      ],
      createdAt: DateTime(2026, 11, 30, 13, 0),
      updatedAt: DateTime(2026, 11, 30, 13, 10),
    ),
    Order(
      id: 'order_3',
      customerId: customer1Id,
      vendorId: verifiedCookId,
      items: const [
        OrderItem(
          dishId: 'dish_2',
          name: 'Molokhia with Rabbit',
          price: 140,
          quantity: 1,
        ),
      ],
      subtotal: 140,
      commission: 14,
      total: 126,
      promoCode: 'WELCOME10',
      status: OrderStatus.delivered,
      statusHistory: [
        StatusEntry(
          status: OrderStatus.placed,
          at: DateTime(2026, 11, 28, 12, 0),
          by: customer1Id,
        ),
        StatusEntry(
          status: OrderStatus.accepted,
          at: DateTime(2026, 11, 28, 12, 5),
          by: verifiedCookId,
        ),
        StatusEntry(
          status: OrderStatus.delivered,
          at: DateTime(2026, 11, 28, 14, 0),
          by: verifiedCookId,
        ),
      ],
      createdAt: DateTime(2026, 11, 28, 12, 0),
      updatedAt: DateTime(2026, 11, 28, 14, 0),
    ),
  ];

  static final reviews = <Review>[
    Review(
      id: 'review_1',
      orderId: 'order_3',
      customerId: customer1Id,
      vendorId: verifiedCookId,
      rating: 5,
      comment: 'Delicious and arrived hot.',
      createdAt: DateTime(2026, 11, 28, 18, 0),
    ),
  ];

  static final vendorStats = <VendorStats>[
    VendorStats(
      vendorId: verifiedCookId,
      ratingAvg: 5,
      ratingCount: 1,
      reviewSummary: 'Customers praise the taste and temperature.',
      summaryAt: DateTime(2026, 11, 29),
    ),
  ];

  static final preferences = <Preferences>[
    const Preferences(
      uid: customer1Id,
      diet: 'vegetarian',
      avoidAllergens: ['nuts'],
      budget: 120,
      maxDistance: 10,
    ),
  ];

  static final recommendations = <Recommendation>[
    Recommendation(
      uid: customer1Id,
      ranking: const [
        RankedDish(
          dishId: 'dish_1',
          reason: 'Because you like vegetarian meals',
        ),
      ],
      generatedAt: DateTime(2026, 12, 1),
    ),
  ];

  static final promoCodes = <PromoCode>[
    const PromoCode(code: 'WELCOME10', percent: 10, maxUses: 100, usedCount: 1),
  ];

  static final subscriptions = <Subscription>[
    const Subscription(
      vendorId: verifiedCookId,
      plan: 'free',
      status: 'active',
    ),
  ];

  static final insights = <Insight>[
    Insight(
      vendorId: verifiedCookId,
      weekOf: DateTime.utc(2026, 11, 23),
      text: 'Molokhia with Rabbit was your top seller this week. Saturday was your busiest day with 1 completed order.',
      metrics: const {
        'orderCount': 1,
        'completedOrders': 1,
        'cancelledOrders': 0,
        'unitsSold': 1,
        'grossSales': 140,
        'bestSellingDish': 'Molokhia with Rabbit',
        'bestSellingQuantity': 1,
        'busiestDay': '2026-11-28',
        'busiestDayOrders': 1,
        'periodStart': '2026-11-22T22:00:00.000Z',
        'periodEnd': '2026-11-29T22:00:00.000Z',
      },
    ),
  ];
}
