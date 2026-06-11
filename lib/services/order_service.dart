import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';
import '../models/other_models.dart';

// ─── Result wrappers ──────────────────────────────────────────────────────────
class OrderResult {
  final bool success;
  final String? orderId;
  final String? errorMessage;

  const OrderResult._({required this.success, this.orderId, this.errorMessage});

  factory OrderResult.ok(String orderId) =>
      OrderResult._(success: true, orderId: orderId);

  factory OrderResult.err(String message) =>
      OrderResult._(success: false, errorMessage: message);
}

class CouponResult {
  final bool success;
  final CouponModel? coupon;
  final double discountAmount;
  final bool isFreeDelivery;
  final String? errorMessage;

  const CouponResult._({
    required this.success,
    this.coupon,
    this.discountAmount = 0,
    this.isFreeDelivery = false,
    this.errorMessage,
  });

  factory CouponResult.ok({
    required CouponModel coupon,
    required double discountAmount,
    bool isFreeDelivery = false,
  }) =>
      CouponResult._(
        success: true,
        coupon: coupon,
        discountAmount: discountAmount,
        isFreeDelivery: isFreeDelivery,
      );

  factory CouponResult.err(String message) =>
      CouponResult._(success: false, errorMessage: message);
}

class EarningsSummary {
  final double today;
  final double thisWeek;
  final double thisMonth;
  final double allTime;
  final int totalOrders;
  final int todayOrders;

  const EarningsSummary({
    this.today = 0,
    this.thisWeek = 0,
    this.thisMonth = 0,
    this.allTime = 0,
    this.totalOrders = 0,
    this.todayOrders = 0,
  });

  factory EarningsSummary.empty() => const EarningsSummary();
}

// ─────────────────────────────────────────────────────────────────────────────
class OrderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _orders => _db.collection('orders');
  CollectionReference get _coupons => _db.collection('coupons');

  // ── Cart (stored as sub-collection under user) ─────────────────────────────

  CollectionReference _cartRef(String userId) =>
      _db.collection('users').doc(userId).collection('cart');

  Stream<List<CartItemModel>> getCartStream(String userId) {
    return _cartRef(userId).snapshots().map((snap) => snap.docs
        .map((d) => CartItemModel.fromMap(d.data() as Map<String, dynamic>))
        .toList());
  }

  Future<void> addToCart(String userId, CartItemModel item) async {
    final ref = _cartRef(userId).doc(item.cartItemId);
    await ref.set(item.toMap());
  }

  Future<void> updateCartItemQty(
      String userId, String cartItemId, int quantity) async {
    if (quantity <= 0) {
      await _cartRef(userId).doc(cartItemId).delete();
    } else {
      await _cartRef(userId).doc(cartItemId).update({'quantity': quantity});
    }
  }

  Future<void> removeFromCart(String userId, String cartItemId) async {
    await _cartRef(userId).doc(cartItemId).delete();
  }

  Future<void> clearCart(String userId) async {
    final snap = await _cartRef(userId).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ── Coupon validation ─────────────────────────────────────────────────────

  Future<CouponResult> validateCoupon({
    required String code,
    required String userId,
    required double cartTotal,
  }) async {
    try {
      final snap = await _coupons
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        return CouponResult.err('Coupon code not found.');
      }

      final coupon = CouponModel.fromFirestore(snap.docs.first);

      if (!coupon.isUsable) {
        if (coupon.isExpired) return CouponResult.err('This coupon has expired.');
        if (coupon.isExhausted) {
          return CouponResult.err('This coupon has reached its usage limit.');
        }
        return CouponResult.err('This coupon is no longer active.');
      }

      if (cartTotal < coupon.minOrderAmount) {
        return CouponResult.err(
            'Minimum order of ₹${coupon.minOrderAmount.toStringAsFixed(0)} required.');
      }

      // Per-user usage check
      if (coupon.perUserLimit != null) {
        final usageSnap = await _db
            .collection('couponUsage')
            .where('couponId', isEqualTo: coupon.id)
            .where('userId', isEqualTo: userId)
            .get();
        if (usageSnap.docs.length >= coupon.perUserLimit!) {
          return CouponResult.err(
              'You have already used this coupon ${coupon.perUserLimit} time(s).');
        }
      }

      final isFreeDelivery = coupon.type == CouponType.freeDelivery;
      final discount = coupon.calculateDiscount(cartTotal);

      return CouponResult.ok(
        coupon: coupon,
        discountAmount: discount,
        isFreeDelivery: isFreeDelivery,
      );
    } catch (e) {
      return CouponResult.err('Failed to validate coupon. Please try again.');
    }
  }

  // ── Place order ───────────────────────────────────────────────────────────

  Future<OrderResult> placeOrder({
    required String customerId,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
    required List<CartItemModel> items,
    required double subtotal,
    required double deliveryCharge,
    required double discountAmount,
    required double totalAmount,
    required PaymentMethod paymentMethod,
    required DeliveryType deliveryType,
    required DateTime requestedDeliveryDate,
    AddressModel? deliveryAddress,
    String? couponCode,
    String? couponId,
    String? deliveryTimeSlot,
    int loyaltyPointsUsed = 0,
    double loyaltyPointsDiscount = 0,
  }) async {
    try {
      final now = DateTime.now();
      final orderNumber =
          'BN-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(8)}';

      final firstEvent = OrderStatusEvent(
        status: OrderStatus.pending,
        timestamp: now,
        note: 'Order placed successfully.',
      );

      final order = OrderModel(
        id: '',
        orderNumber: orderNumber,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        items: items,
        subtotal: subtotal,
        deliveryCharge: deliveryCharge,
        discountAmount: discountAmount,
        couponCode: couponCode,
        loyaltyPointsUsed: loyaltyPointsUsed,
        loyaltyPointsDiscount: loyaltyPointsDiscount,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        paymentStatus: paymentMethod == PaymentMethod.cashOnDelivery
            ? PaymentStatus.pending
            : PaymentStatus.paid,
        deliveryType: deliveryType,
        deliveryAddress: deliveryAddress,
        requestedDeliveryDate: requestedDeliveryDate,
        deliveryTimeSlot: deliveryTimeSlot,
        status: OrderStatus.pending,
        statusHistory: [firstEvent],
        loyaltyPointsEarned: (totalAmount / 10).floor(),
        createdAt: now,
        updatedAt: now,
      );

      final ref = await _orders.add(order.toFirestore());

      // Record coupon usage
      if (couponId != null && couponCode != null) {
        await _db.collection('couponUsage').add({
          'couponId': couponId,
          'couponCode': couponCode,
          'userId': customerId,
          'orderId': ref.id,
          'usedAt': FieldValue.serverTimestamp(),
        });
        await _coupons.doc(couponId).update({
          'currentUsageCount': FieldValue.increment(1),
        });
      }

      // Clear cart
      await clearCart(customerId);

      // Update user stats
      await _db.collection('users').doc(customerId).update({
        'totalOrdersCount': FieldValue.increment(1),
        'totalAmountSpent': FieldValue.increment(totalAmount),
      });

      return OrderResult.ok(ref.id);
    } catch (e) {
      return OrderResult.err('Failed to place order. Please try again.');
    }
  }

  // ── Customer order queries ────────────────────────────────────────────────

  Stream<List<OrderModel>> getCustomerOrdersStream(String customerId) {
    return _orders
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snap) {
          final orders = snap.docs.map((d) => OrderModel.fromFirestore(d)).toList();
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  Stream<List<OrderModel>> getActiveOrdersStream(String customerId) {
    return _orders
        .where('customerId', isEqualTo: customerId)
        .where('status',
        whereNotIn: ['delivered', 'cancelled', 'refunded'])
        .snapshots()
        .map((snap) {
          final orders = snap.docs.map((d) => OrderModel.fromFirestore(d)).toList();
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  Future<OrderModel?> getOrderById(String orderId) async {
    final doc = await _orders.doc(orderId).get();
    if (!doc.exists) return null;
    return OrderModel.fromFirestore(doc);
  }

  // ── Baker order queries ───────────────────────────────────────────────────

  Stream<List<OrderModel>> getAllOrdersForBakerStream() {
    return _orders
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
        snap.docs.map((d) => OrderModel.fromFirestore(d)).toList());
  }

  Stream<List<OrderModel>> getOrdersByStatusStream(OrderStatus status) {
    return _orders
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
        snap.docs.map((d) => OrderModel.fromFirestore(d)).toList());
  }

  Stream<List<OrderModel>> getTodaysOrdersStream() {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));
    return _orders
        .where('createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((snap) {
          final orders = snap.docs.map((d) => OrderModel.fromFirestore(d)).toList();
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  // ── Update order status (baker) ───────────────────────────────────────────

  Future<bool> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? note,
    String? estimatedReadyTime,
  }) async {
    try {
      final newEvent = OrderStatusEvent(
        status: newStatus,
        timestamp: DateTime.now(),
        note: note,
      );

      final updates = <String, dynamic>{
        'status': newStatus.name,
        'statusHistory': FieldValue.arrayUnion([newEvent.toMap()]),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (estimatedReadyTime != null) {
        updates['estimatedReadyTime'] = estimatedReadyTime;
      }

      if (newStatus == OrderStatus.delivered) {
        final doc = await _orders.doc(orderId).get();
        final order = OrderModel.fromFirestore(doc);
        // Award loyalty points
        await _db.collection('users').doc(order.customerId).update({
          'loyaltyPoints':
          FieldValue.increment(order.loyaltyPointsEarned),
        });
        updates['paymentStatus'] = PaymentStatus.paid.name;
      }

      await _orders.doc(orderId).update(updates);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Cancel order ──────────────────────────────────────────────────────────

  Future<OrderResult> cancelOrder({
    required String orderId,
    required String cancelledBy, // 'customer' or 'baker'
    required String reason,
  }) async {
    try {
      final doc = await _orders.doc(orderId).get();
      final order = OrderModel.fromFirestore(doc);

      if (!order.isCancellable) {
        return OrderResult.err(
            'This order can no longer be cancelled.');
      }

      final event = OrderStatusEvent(
        status: OrderStatus.cancelled,
        timestamp: DateTime.now(),
        note: reason,
      );

      await _orders.doc(orderId).update({
        'status': OrderStatus.cancelled.name,
        'cancellationReason': reason,
        'cancelledBy': cancelledBy,
        'cancelledAt': FieldValue.serverTimestamp(),
        'statusHistory': FieldValue.arrayUnion([event.toMap()]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return OrderResult.ok(orderId);
    } catch (e) {
      return OrderResult.err('Failed to cancel order.');
    }
  }

  // ── Submit review ─────────────────────────────────────────────────────────

  Future<bool> submitReview({
    required String orderId,
    required String productId,
    required String customerId,
    required String customerName,
    required double rating,
    String? reviewText,
    List<String> imageUrls = const [],
    String? customerAvatarUrl,
  }) async {
    try {
      final review = ReviewModel(
        id: '',
        productId: productId,
        orderId: orderId,
        customerId: customerId,
        customerName: customerName,
        customerAvatarUrl: customerAvatarUrl,
        rating: rating,
        reviewText: reviewText,
        imageUrls: imageUrls,
        isVerifiedPurchase: true,
        createdAt: DateTime.now(),
      );

      await _db.collection('reviews').add(review.toFirestore());

      // Recalculate product average rating
      final reviewsSnap = await _db
          .collection('reviews')
          .where('productId', isEqualTo: productId)
          .where('isVisible', isEqualTo: true)
          .get();

      final ratings = reviewsSnap.docs
          .map((d) => (d.data() as Map<String, dynamic>)['rating'] as num)
          .toList();
      final avg = ratings.isEmpty
          ? 0.0
          : ratings.reduce((a, b) => a + b) / ratings.length;

      await _db.collection('products').doc(productId).update({
        'averageRating': avg,
        'reviewCount': ratings.length,
      });

      // Mark order as reviewed
      await _orders.doc(orderId).update({
        'reviewRating': rating,
        'reviewText': reviewText,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Earnings summary ──────────────────────────────────────────────────────

  Future<EarningsSummary> getEarningsSummary() async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
      final monthStart = DateTime(now.year, now.month, 1);

      final allSnap = await _orders
          .where('status', isEqualTo: OrderStatus.delivered.name)
          .get();

      double allTime = 0;
      double today = 0;
      double thisWeek = 0;
      double thisMonth = 0;
      int todayOrders = 0;

      for (final doc in allSnap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final amount = (data['totalAmount'] ?? 0).toDouble();
        final createdAt =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

        allTime += amount;
        if (createdAt.isAfter(todayStart)) {
          today += amount;
          todayOrders++;
        }
        if (createdAt.isAfter(weekStart)) thisWeek += amount;
        if (createdAt.isAfter(monthStart)) thisMonth += amount;
      }

      return EarningsSummary(
        today: today,
        thisWeek: thisWeek,
        thisMonth: thisMonth,
        allTime: allTime,
        totalOrders: allSnap.docs.length,
        todayOrders: todayOrders,
      );
    } catch (_) {
      return const EarningsSummary();
    }
  }
}
