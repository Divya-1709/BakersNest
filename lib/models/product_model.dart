// ─────────────────────────────────────────────────────────────────────────────
// Product Model
// Covers: multi-image, variants, addons, dietary tags, inventory, reviews,
//         pre-order slots, custom message on cake, availability schedule
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';

enum ProductStatus { active, outOfStock, hidden, discontinued }

// A size/weight variant: "500g / ₹450", "1kg / ₹850"
class ProductVariant {
  final String id;
  final String label; // "500g", "1 kg", "6 inch", "8 inch"
  final double price;
  final double? discountedPrice; // null if no discount
  final bool isAvailable;

  const ProductVariant({
    required this.id,
    required this.label,
    required this.price,
    this.discountedPrice,
    this.isAvailable = true,
  });

  double get effectivePrice => discountedPrice ?? price;

  bool get hasDiscount =>
      discountedPrice != null && discountedPrice! < price;

  double get discountPercent => hasDiscount
      ? ((price - discountedPrice!) / price * 100).roundToDouble()
      : 0;

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      id: map['id'] ?? '',
      label: map['label'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      discountedPrice: map['discountedPrice'] != null
          ? (map['discountedPrice']).toDouble()
          : null,
      isAvailable: map['isAvailable'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'price': price,
    'discountedPrice': discountedPrice,
    'isAvailable': isAvailable,
  };
}

// Add-ons: "Extra cream / ₹30", "Custom message on cake / ₹20"
class ProductAddon {
  final String id;
  final String name;
  final double price; // 0 = free
  final bool isRequired; // must select (e.g. flavour choice)
  final bool allowMultiple;

  const ProductAddon({
    required this.id,
    required this.name,
    required this.price,
    this.isRequired = false,
    this.allowMultiple = false,
  });

  factory ProductAddon.fromMap(Map<String, dynamic> map) {
    return ProductAddon(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      isRequired: map['isRequired'] ?? false,
      allowMultiple: map['allowMultiple'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'price': price,
    'isRequired': isRequired,
    'allowMultiple': allowMultiple,
  };
}

class ProductModel {
  final String id;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName; // denormalized for display
  final List<String> imageUrls; // multiple images, first = thumbnail
  final List<String> videoUrls; // optional videos
  final ProductStatus status;

  // Pricing — use variants for size-based pricing
  // basePrice is the starting price shown on the card
  final double basePrice;
  final double? discountedPrice;
  final List<ProductVariant> variants;

  // Customisation
  final List<ProductAddon> addons;
  final bool allowCustomMessage; // "Write on cake" text
  final int maxCustomMessageLength;
  final bool allowCustomFlavour;
  final List<String> availableFlavours; // "chocolate", "vanilla", "red velvet"

  // Dietary / Allergen tags
  final bool isEggless;
  final bool isVegan;
  final bool isGlutenFree;
  final bool containsNuts;
  final bool containsDairy;
  final List<String> allergens; // free-form list

  // Inventory & Lead time
  final int? maxOrdersPerDay; // null = unlimited
  final int preparationTimeHours; // "ready in 24 hrs"
  final bool requiresPreOrder; // must order N hours in advance
  final int preOrderHoursRequired; // e.g. 48

  // Availability schedule (baker can set which days item is available)
  final List<int> availableDays; // 1=Mon..7=Sun, empty=all days

  // Reviews (denormalized for fast card rendering)
  final double averageRating; // 0.0 – 5.0
  final int reviewCount;

  // Searchability
  final List<String> searchTags; // baker-defined tags like "birthday", "custom"
  final bool isFeatured; // shown in featured banner on home
  final bool isNewArrival; // "New" badge
  final bool isBestSeller; // "Best Seller" badge

  // Timestamps
  final int sortOrder; // manual override for display sequence
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    this.imageUrls = const [],
    this.videoUrls = const [],
    this.status = ProductStatus.active,
    required this.basePrice,
    this.discountedPrice,
    this.variants = const [],
    this.addons = const [],
    this.allowCustomMessage = false,
    this.maxCustomMessageLength = 30,
    this.allowCustomFlavour = false,
    this.availableFlavours = const [],
    this.isEggless = false,
    this.isVegan = false,
    this.isGlutenFree = false,
    this.containsNuts = false,
    this.containsDairy = true,
    this.allergens = const [],
    this.maxOrdersPerDay,
    this.preparationTimeHours = 24,
    this.requiresPreOrder = false,
    this.preOrderHoursRequired = 24,
    this.availableDays = const [],
    this.averageRating = 0,
    this.reviewCount = 0,
    this.searchTags = const [],
    this.isFeatured = false,
    this.isNewArrival = false,
    this.isBestSeller = false,
    this.sortOrder = 0,
    required this.createdAt,
    this.updatedAt,
  });

  // Display price — lowest variant or base
  double get displayPrice {
    if (discountedPrice != null) return discountedPrice!;
    if (variants.isNotEmpty) {
      final available = variants.where((v) => v.isAvailable).toList();
      if (available.isNotEmpty) {
        return available
            .map((v) => v.effectivePrice)
            .reduce((a, b) => a < b ? a : b);
      }
    }
    return basePrice;
  }

  bool get hasDiscount =>
      discountedPrice != null && discountedPrice! < basePrice;

  double get discountPercent => hasDiscount
      ? ((basePrice - discountedPrice!) / basePrice * 100).roundToDouble()
      : 0;

  bool get isAvailable => status == ProductStatus.active;

  String? get thumbnailUrl =>
      imageUrls.isNotEmpty ? imageUrls.first : null;

  // Is available on a given day (1=Mon..7=Sun)
  bool isAvailableOn(int weekday) =>
      availableDays.isEmpty || availableDays.contains(weekday);

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      categoryId: data['categoryId'] ?? '',
      categoryName: data['categoryName'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      videoUrls: List<String>.from(data['videoUrls'] ?? []),
      status: _parseStatus(data['status']),
      basePrice: (data['basePrice'] ?? 0).toDouble(),
      discountedPrice: data['discountedPrice'] != null
          ? (data['discountedPrice']).toDouble()
          : null,
      variants: (data['variants'] as List<dynamic>? ?? [])
          .map((v) => ProductVariant.fromMap(v as Map<String, dynamic>))
          .toList(),
      addons: (data['addons'] as List<dynamic>? ?? [])
          .map((a) => ProductAddon.fromMap(a as Map<String, dynamic>))
          .toList(),
      allowCustomMessage: data['allowCustomMessage'] ?? false,
      maxCustomMessageLength: data['maxCustomMessageLength'] ?? 30,
      allowCustomFlavour: data['allowCustomFlavour'] ?? false,
      availableFlavours:
      List<String>.from(data['availableFlavours'] ?? []),
      isEggless: data['isEggless'] ?? false,
      isVegan: data['isVegan'] ?? false,
      isGlutenFree: data['isGlutenFree'] ?? false,
      containsNuts: data['containsNuts'] ?? false,
      containsDairy: data['containsDairy'] ?? true,
      allergens: List<String>.from(data['allergens'] ?? []),
      maxOrdersPerDay: data['maxOrdersPerDay'],
      preparationTimeHours: data['preparationTimeHours'] ?? 24,
      requiresPreOrder: data['requiresPreOrder'] ?? false,
      preOrderHoursRequired: data['preOrderHoursRequired'] ?? 24,
      availableDays: List<int>.from(data['availableDays'] ?? []),
      averageRating: (data['averageRating'] ?? 0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      searchTags: List<String>.from(data['searchTags'] ?? []),
      isFeatured: data['isFeatured'] ?? false,
      isNewArrival: data['isNewArrival'] ?? false,
      isBestSeller: data['isBestSeller'] ?? false,
      sortOrder: data['sortOrder'] ?? 0,
      createdAt:
      (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'imageUrls': imageUrls,
    'videoUrls': videoUrls,
    'status': status.name,
    'basePrice': basePrice,
    'discountedPrice': discountedPrice,
    'variants': variants.map((v) => v.toMap()).toList(),
    'addons': addons.map((a) => a.toMap()).toList(),
    'allowCustomMessage': allowCustomMessage,
    'maxCustomMessageLength': maxCustomMessageLength,
    'allowCustomFlavour': allowCustomFlavour,
    'availableFlavours': availableFlavours,
    'isEggless': isEggless,
    'isVegan': isVegan,
    'isGlutenFree': isGlutenFree,
    'containsNuts': containsNuts,
    'containsDairy': containsDairy,
    'allergens': allergens,
    'maxOrdersPerDay': maxOrdersPerDay,
    'preparationTimeHours': preparationTimeHours,
    'requiresPreOrder': requiresPreOrder,
    'preOrderHoursRequired': preOrderHoursRequired,
    'availableDays': availableDays,
    'averageRating': averageRating,
    'reviewCount': reviewCount,
    'searchTags': searchTags,
    'isFeatured': isFeatured,
    'isNewArrival': isNewArrival,
    'isBestSeller': isBestSeller,
    'sortOrder': sortOrder,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt':
    updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
  };

  static ProductStatus _parseStatus(String? s) {
    switch (s) {
      case 'outOfStock':
        return ProductStatus.outOfStock;
      case 'hidden':
        return ProductStatus.hidden;
      case 'discontinued':
        return ProductStatus.discontinued;
      default:
        return ProductStatus.active;
    }
  }

  // Search match — used for local filtering
  bool matchesSearch(String query) {
    final q = query.toLowerCase();
    return name.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        categoryName.toLowerCase().contains(q) ||
        searchTags.any((t) => t.toLowerCase().contains(q));
  }

  ProductModel copyWith({
    String? name,
    String? description,
    String? categoryId,
    String? categoryName,
    List<String>? imageUrls,
    List<String>? videoUrls,
    ProductStatus? status,
    double? basePrice,
    double? discountedPrice,
    List<ProductVariant>? variants,
    List<ProductAddon>? addons,
    bool? allowCustomMessage,
    bool? allowCustomFlavour,
    List<String>? availableFlavours,
    bool? isEggless,
    bool? isVegan,
    bool? isGlutenFree,
    bool? containsNuts,
    bool? containsDairy,
    List<String>? allergens,
    int? maxOrdersPerDay,
    int? preparationTimeHours,
    bool? requiresPreOrder,
    int? preOrderHoursRequired,
    List<int>? availableDays,
    double? averageRating,
    int? reviewCount,
    List<String>? searchTags,
    bool? isFeatured,
    bool? isNewArrival,
    bool? isBestSeller,
    int? sortOrder,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      imageUrls: imageUrls ?? this.imageUrls,
      videoUrls: videoUrls ?? this.videoUrls,
      status: status ?? this.status,
      basePrice: basePrice ?? this.basePrice,
      discountedPrice: discountedPrice ?? this.discountedPrice,
      variants: variants ?? this.variants,
      addons: addons ?? this.addons,
      allowCustomMessage: allowCustomMessage ?? this.allowCustomMessage,
      maxCustomMessageLength: maxCustomMessageLength,
      allowCustomFlavour: allowCustomFlavour ?? this.allowCustomFlavour,
      availableFlavours: availableFlavours ?? this.availableFlavours,
      isEggless: isEggless ?? this.isEggless,
      isVegan: isVegan ?? this.isVegan,
      isGlutenFree: isGlutenFree ?? this.isGlutenFree,
      containsNuts: containsNuts ?? this.containsNuts,
      containsDairy: containsDairy ?? this.containsDairy,
      allergens: allergens ?? this.allergens,
      maxOrdersPerDay: maxOrdersPerDay ?? this.maxOrdersPerDay,
      preparationTimeHours:
      preparationTimeHours ?? this.preparationTimeHours,
      requiresPreOrder: requiresPreOrder ?? this.requiresPreOrder,
      preOrderHoursRequired:
      preOrderHoursRequired ?? this.preOrderHoursRequired,
      availableDays: availableDays ?? this.availableDays,
      averageRating: averageRating ?? this.averageRating,
      reviewCount: reviewCount ?? this.reviewCount,
      searchTags: searchTags ?? this.searchTags,
      isFeatured: isFeatured ?? this.isFeatured,
      isNewArrival: isNewArrival ?? this.isNewArrival,
      isBestSeller: isBestSeller ?? this.isBestSeller,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}