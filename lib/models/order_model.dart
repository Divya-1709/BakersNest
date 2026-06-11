// ─────────────────────────────────────────────────────────────────────────────
// Order Model
// Covers: full order lifecycle, payment, delivery, cancellation,
//         refund, baker notes, customer review, loyalty points
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cart_item_model.dart';
import 'user_model.dart';

enum OrderStatus {
  pending,        // just placed, awaiting baker confirmation
  confirmed,      // baker accepted
  inProgress,     // baker is baking
  readyForPickup, // ready, waiting for pickup / delivery
  outForDelivery, // with delivery person
  delivered,      // completed successfully
  cancelled,      // cancelled by customer or baker
  refundInitiated,
  refunded,
}

enum PaymentMethod {
  cashOnDelivery,
  upi,
  card,
  netBanking,
  wallet,
}

enum PaymentStatus {
  pending,
  paid,
  failed,
  refundPending,
  refunded,
}

enum DeliveryType {
  homeDelivery,
  selfPickup,
}

// A snapshot of a status change with timestamp and optional note
class OrderStatusEvent {
  final OrderStatus status;
  final DateTime timestamp;
  final String? note; // baker's message at this step

  const OrderStatusEvent({
    required this.status,
    required this.timestamp,
    this.note,
  });

  factory OrderStatusEvent.fromMap(Map<String, dynamic> map) {
    return OrderStatusEvent(
      status: _parseStatus(map['status']),
      timestamp:
      (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      note: map['note'],
    );
  }

  Map<String, dynamic> toMap() => {
    'status': status.name,
    'timestamp': Timestamp.fromDate(timestamp),
    'note': note,
  };

  static OrderStatus _parseStatus(String? s) {
    return OrderStatus.values.firstWhere(
          (e) => e.name == s,
      orElse: () => OrderStatus.pending,
    );
  }
}

class OrderModel {
  final String id; // Firestore doc ID
  final String orderNumber; // human-readable: "BN-20240324-001"
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;

  // Items
  final List<CartItemModel> items;

  // Pricing breakdown
  final double subtotal;
  final double deliveryCharge;
  final double discountAmount; // from coupon
  final String? couponCode;
  final int loyaltyPointsUsed;
  final double loyaltyPointsDiscount; // ₹ value
  final double totalAmount; // final payable

  // Payment
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String? paymentTransactionId; // UPI ref / card auth

  // Delivery
  final DeliveryType deliveryType;
  final AddressModel? deliveryAddress; // null for pickup
  final DateTime requestedDeliveryDate;
  final String? deliveryTimeSlot; // "10am–12pm"
  final String? deliveryPersonName;
  final String? deliveryPersonPhone;

  // Status tracking
  final OrderStatus status;
  final List<OrderStatusEvent> statusHistory; // full audit trail

  // Baker
  final String? bakerNote; // private note from baker
  final String? estimatedReadyTime; // "ready by 5pm today"

  // Cancellation
  final String? cancellationReason;
  final String? cancelledBy; // "customer" or "baker"
  final DateTime? cancelledAt;

  // Refund
  final double? refundAmount;
  final String? refundNote;
  final DateTime? refundedAt;

  // Review (submitted after delivery)
  final double? reviewRating; // 1–5
  final String? reviewText;
  final DateTime? reviewedAt;

  // Loyalty
  final int loyaltyPointsEarned; // awarded after delivery

  final DateTime createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.items,
    required this.subtotal,
    this.deliveryCharge = 0,
    this.discountAmount = 0,
    this.couponCode,
    this.loyaltyPointsUsed = 0,
    this.loyaltyPointsDiscount = 0,
    required this.totalAmount,
    required this.paymentMethod,
    this.paymentStatus = PaymentStatus.pending,
    this.paymentTransactionId,
    required this.deliveryType,
    this.deliveryAddress,
    required this.requestedDeliveryDate,
    this.deliveryTimeSlot,
    this.deliveryPersonName,
    this.deliveryPersonPhone,
    this.status = OrderStatus.pending,
    this.statusHistory = const [],
    this.bakerNote,
    this.estimatedReadyTime,
    this.cancellationReason,
    this.cancelledBy,
    this.cancelledAt,
    this.refundAmount,
    this.refundNote,
    this.refundedAt,
    this.reviewRating,
    this.reviewText,
    this.reviewedAt,
    this.loyaltyPointsEarned = 0,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isCancellable =>
      status == OrderStatus.pending || status == OrderStatus.confirmed;

  bool get isReviewable =>
      status == OrderStatus.delivered && reviewRating == null;

  bool get isActive => ![
    OrderStatus.delivered,
    OrderStatus.cancelled,
    OrderStatus.refunded,
  ].contains(status);

  // Readable status label for UI
  String get statusLabel {
    switch (status) {
      case OrderStatus.pending:
        return 'Order Placed';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.inProgress:
        return 'Being Prepared';
      case OrderStatus.readyForPickup:
        return deliveryType == DeliveryType.selfPickup
            ? 'Ready for Pickup'
            : 'Ready for Delivery';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
      case OrderStatus.refundInitiated:
        return 'Refund Initiated';
      case OrderStatus.refunded:
        return 'Refunded';
    }
  }

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      orderNumber: data['orderNumber'] ?? '',
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      items: (data['items'] as List<dynamic>? ?? [])
          .map((i) => CartItemModel.fromMap(i as Map<String, dynamic>))
          .toList(),
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      deliveryCharge: (data['deliveryCharge'] ?? 0).toDouble(),
      discountAmount: (data['discountAmount'] ?? 0).toDouble(),
      couponCode: data['couponCode'],
      loyaltyPointsUsed: data['loyaltyPointsUsed'] ?? 0,
      loyaltyPointsDiscount:
      (data['loyaltyPointsDiscount'] ?? 0).toDouble(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      paymentMethod: _parsePaymentMethod(data['paymentMethod']),
      paymentStatus: _parsePaymentStatus(data['paymentStatus']),
      paymentTransactionId: data['paymentTransactionId'],
      deliveryType: data['deliveryType'] == 'selfPickup'
          ? DeliveryType.selfPickup
          : DeliveryType.homeDelivery,
      deliveryAddress: data['deliveryAddress'] != null
          ? AddressModel.fromMap(
          data['deliveryAddress'] as Map<String, dynamic>)
          : null,
      requestedDeliveryDate:
      (data['requestedDeliveryDate'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      deliveryTimeSlot: data['deliveryTimeSlot'],
      deliveryPersonName: data['deliveryPersonName'],
      deliveryPersonPhone: data['deliveryPersonPhone'],
      status: _parseOrderStatus(data['status']),
      statusHistory: (data['statusHistory'] as List<dynamic>? ?? [])
          .map((e) =>
          OrderStatusEvent.fromMap(e as Map<String, dynamic>))
          .toList(),
      bakerNote: data['bakerNote'],
      estimatedReadyTime: data['estimatedReadyTime'],
      cancellationReason: data['cancellationReason'],
      cancelledBy: data['cancelledBy'],
      cancelledAt: (data['cancelledAt'] as Timestamp?)?.toDate(),
      refundAmount: data['refundAmount'] != null
          ? (data['refundAmount']).toDouble()
          : null,
      refundNote: data['refundNote'],
      refundedAt: (data['refundedAt'] as Timestamp?)?.toDate(),
      reviewRating: data['reviewRating'] != null
          ? (data['reviewRating']).toDouble()
          : null,
      reviewText: data['reviewText'],
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      loyaltyPointsEarned: data['loyaltyPointsEarned'] ?? 0,
      createdAt:
      (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'orderNumber': orderNumber,
    'customerId': customerId,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'customerEmail': customerEmail,
    'items': items.map((i) => i.toMap()).toList(),
    'subtotal': subtotal,
    'deliveryCharge': deliveryCharge,
    'discountAmount': discountAmount,
    'couponCode': couponCode,
    'loyaltyPointsUsed': loyaltyPointsUsed,
    'loyaltyPointsDiscount': loyaltyPointsDiscount,
    'totalAmount': totalAmount,
    'paymentMethod': paymentMethod.name,
    'paymentStatus': paymentStatus.name,
    'paymentTransactionId': paymentTransactionId,
    'deliveryType': deliveryType.name,
    'deliveryAddress': deliveryAddress?.toMap(),
    'requestedDeliveryDate':
    Timestamp.fromDate(requestedDeliveryDate),
    'deliveryTimeSlot': deliveryTimeSlot,
    'deliveryPersonName': deliveryPersonName,
    'deliveryPersonPhone': deliveryPersonPhone,
    'status': status.name,
    'statusHistory':
    statusHistory.map((e) => e.toMap()).toList(),
    'bakerNote': bakerNote,
    'estimatedReadyTime': estimatedReadyTime,
    'cancellationReason': cancellationReason,
    'cancelledBy': cancelledBy,
    'cancelledAt': cancelledAt != null
        ? Timestamp.fromDate(cancelledAt!)
        : null,
    'refundAmount': refundAmount,
    'refundNote': refundNote,
    'refundedAt':
    refundedAt != null ? Timestamp.fromDate(refundedAt!) : null,
    'reviewRating': reviewRating,
    'reviewText': reviewText,
    'reviewedAt':
    reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    'loyaltyPointsEarned': loyaltyPointsEarned,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt':
    updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
  };

  static OrderStatus _parseOrderStatus(String? s) => OrderStatus.values
      .firstWhere((e) => e.name == s, orElse: () => OrderStatus.pending);

  static PaymentMethod _parsePaymentMethod(String? s) =>
      PaymentMethod.values.firstWhere((e) => e.name == s,
          orElse: () => PaymentMethod.cashOnDelivery);

  static PaymentStatus _parsePaymentStatus(String? s) =>
      PaymentStatus.values.firstWhere((e) => e.name == s,
          orElse: () => PaymentStatus.pending);
}