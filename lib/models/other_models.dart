// ─────────────────────────────────────────────────────────────────────────────
// Review Model
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final String id;
  final String productId;
  final String orderId;
  final String customerId;
  final String customerName;
  final String? customerAvatarUrl;
  final double rating; // 1–5
  final String? reviewText;
  final List<String> imageUrls; // customer can attach photos
  final bool isVerifiedPurchase; // always true since we link to orderId
  final bool isVisible; // baker can hide offensive reviews
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.productId,
    required this.orderId,
    required this.customerId,
    required this.customerName,
    this.customerAvatarUrl,
    required this.rating,
    this.reviewText,
    this.imageUrls = const [],
    this.isVerifiedPurchase = true,
    this.isVisible = true,
    required this.createdAt,
  });

  factory ReviewModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReviewModel(
      id: doc.id,
      productId: data['productId'] ?? '',
      orderId: data['orderId'] ?? '',
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerAvatarUrl: data['customerAvatarUrl'],
      rating: (data['rating'] ?? 0).toDouble(),
      reviewText: data['reviewText'],
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      isVerifiedPurchase: data['isVerifiedPurchase'] ?? true,
      isVisible: data['isVisible'] ?? true,
      createdAt:
      (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'productId': productId,
    'orderId': orderId,
    'customerId': customerId,
    'customerName': customerName,
    'customerAvatarUrl': customerAvatarUrl,
    'rating': rating,
    'reviewText': reviewText,
    'imageUrls': imageUrls,
    'isVerifiedPurchase': isVerifiedPurchase,
    'isVisible': isVisible,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Coupon Model
// ─────────────────────────────────────────────────────────────────────────────

enum CouponType {
  percentageOff, // 20% off
  flatOff,       // ₹50 off
  freeDelivery,  // waive delivery charge
}

class CouponModel {
  final String id;
  final String code; // "BAKE20", "WELCOME50"
  final String title; // "20% off on all orders"
  final String? description;
  final CouponType type;
  final double value; // percent or flat amount
  final double? maxDiscountAmount; // cap for percentage coupons
  final double minOrderAmount; // minimum cart value to apply
  final bool isActive;
  final DateTime validFrom;
  final DateTime validUntil;
  final int? totalUsageLimit; // null = unlimited
  final int currentUsageCount;
  final int? perUserLimit; // max times one user can use
  final List<String>? applicableCategoryIds; // null = all categories
  final List<String>? applicableProductIds;  // null = all products

  const CouponModel({
    required this.id,
    required this.code,
    required this.title,
    this.description,
    required this.type,
    required this.value,
    this.maxDiscountAmount,
    this.minOrderAmount = 0,
    this.isActive = true,
    required this.validFrom,
    required this.validUntil,
    this.totalUsageLimit,
    this.currentUsageCount = 0,
    this.perUserLimit,
    this.applicableCategoryIds,
    this.applicableProductIds,
  });

  bool get isExpired => DateTime.now().isAfter(validUntil);
  bool get isExhausted =>
      totalUsageLimit != null && currentUsageCount >= totalUsageLimit!;
  bool get isUsable => isActive && !isExpired && !isExhausted;

  double calculateDiscount(double cartTotal) {
    if (!isUsable || cartTotal < minOrderAmount) return 0;
    if (type == CouponType.freeDelivery) return 0; // handled separately
    if (type == CouponType.flatOff) return value > cartTotal ? cartTotal : value;
    // percentage
    final discount = cartTotal * value / 100;
    if (maxDiscountAmount != null && discount > maxDiscountAmount!) {
      return maxDiscountAmount!;
    }
    return discount;
  }

  factory CouponModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CouponModel(
      id: doc.id,
      code: data['code'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      type: CouponType.values.firstWhere(
              (e) => e.name == data['type'],
          orElse: () => CouponType.flatOff),
      value: (data['value'] ?? 0).toDouble(),
      maxDiscountAmount: data['maxDiscountAmount'] != null
          ? (data['maxDiscountAmount']).toDouble()
          : null,
      minOrderAmount: (data['minOrderAmount'] ?? 0).toDouble(),
      isActive: data['isActive'] ?? true,
      validFrom:
      (data['validFrom'] as Timestamp?)?.toDate() ?? DateTime.now(),
      validUntil: (data['validUntil'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 30)),
      totalUsageLimit: data['totalUsageLimit'],
      currentUsageCount: data['currentUsageCount'] ?? 0,
      perUserLimit: data['perUserLimit'],
      applicableCategoryIds: data['applicableCategoryIds'] != null
          ? List<String>.from(data['applicableCategoryIds'])
          : null,
      applicableProductIds: data['applicableProductIds'] != null
          ? List<String>.from(data['applicableProductIds'])
          : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'code': code,
    'title': title,
    'description': description,
    'type': type.name,
    'value': value,
    'maxDiscountAmount': maxDiscountAmount,
    'minOrderAmount': minOrderAmount,
    'isActive': isActive,
    'validFrom': Timestamp.fromDate(validFrom),
    'validUntil': Timestamp.fromDate(validUntil),
    'totalUsageLimit': totalUsageLimit,
    'currentUsageCount': currentUsageCount,
    'perUserLimit': perUserLimit,
    'applicableCategoryIds': applicableCategoryIds,
    'applicableProductIds': applicableProductIds,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Notification Model
// ─────────────────────────────────────────────────────────────────────────────

enum NotificationType {
  orderPlaced,
  orderConfirmed,
  orderInProgress,
  orderReady,
  orderOutForDelivery,
  orderDelivered,
  orderCancelled,
  refundProcessed,
  newProductAdded,
  offerAlert,
  loyaltyPointsAdded,
  reviewRequest,
  systemMessage,
}

class NotificationModel {
  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final String? imageUrl;
  final String? orderId; // deeplink target
  final String? productId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.imageUrl,
    this.orderId,
    this.productId,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: NotificationType.values.firstWhere(
              (e) => e.name == data['type'],
          orElse: () => NotificationType.systemMessage),
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      imageUrl: data['imageUrl'],
      orderId: data['orderId'],
      productId: data['productId'],
      isRead: data['isRead'] ?? false,
      createdAt:
      (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'type': type.name,
    'title': title,
    'body': body,
    'imageUrl': imageUrl,
    'orderId': orderId,
    'productId': productId,
    'isRead': isRead,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Banner / Promotional Model  (home screen hero cards)
// ─────────────────────────────────────────────────────────────────────────────

enum BannerActionType {
  openCategory,
  openProduct,
  openCoupon,
  openUrl,
  none,
}

class BannerModel {
  final String id;
  final String imageUrl;
  final String title;
  final String? subtitle;
  final BannerActionType actionType;
  final String? actionValue; // categoryId, productId, coupon code, or URL
  final int displayOrder;
  final bool isActive;
  final DateTime? validUntil;

  const BannerModel({
    required this.id,
    required this.imageUrl,
    required this.title,
    this.subtitle,
    this.actionType = BannerActionType.none,
    this.actionValue,
    this.displayOrder = 0,
    this.isActive = true,
    this.validUntil,
  });

  bool get isExpired =>
      validUntil != null && DateTime.now().isAfter(validUntil!);

  factory BannerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BannerModel(
      id: doc.id,
      imageUrl: data['imageUrl'] ?? '',
      title: data['title'] ?? '',
      subtitle: data['subtitle'],
      actionType: BannerActionType.values.firstWhere(
              (e) => e.name == data['actionType'],
          orElse: () => BannerActionType.none),
      actionValue: data['actionValue'],
      displayOrder: data['displayOrder'] ?? 0,
      isActive: data['isActive'] ?? true,
      validUntil: (data['validUntil'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'imageUrl': imageUrl,
    'title': title,
    'subtitle': subtitle,
    'actionType': actionType.name,
    'actionValue': actionValue,
    'displayOrder': displayOrder,
    'isActive': isActive,
    'validUntil':
    validUntil != null ? Timestamp.fromDate(validUntil!) : null,
  };
}