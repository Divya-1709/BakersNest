import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/other_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference _notifRef(String userId) =>
      _db.collection('users').doc(userId).collection('notifications');

  // ── Streams ───────────────────────────────────────────────────────────────

  Stream<List<NotificationModel>> getNotificationsStream(String userId) {
    return _notifRef(userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => NotificationModel.fromFirestore(d))
        .toList());
  }

  Stream<int> getUnreadCountStream(String userId) {
    return _notifRef(userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  // ── Mark read ─────────────────────────────────────────────────────────────

  Future<void> markAsRead(String userId, String notificationId) async {
    await _notifRef(userId).doc(notificationId).update({'isRead': true});
  }

  Future<void> markAllAsRead(String userId) async {
    final snap =
    await _notifRef(userId).where('isRead', isEqualTo: false).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> clearAllNotifications(String userId) async {
    final snap = await _notifRef(userId).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ── Internal helper ───────────────────────────────────────────────────────

  Future<void> _send({
    required String userId,
    required NotificationType type,
    required String title,
    required String body,
    String? orderId,
    String? productId,
    String? imageUrl,
  }) async {
    final notif = NotificationModel(
      id: '',
      userId: userId,
      type: type,
      title: title,
      body: body,
      imageUrl: imageUrl,
      orderId: orderId,
      productId: productId,
      isRead: false,
      createdAt: DateTime.now(),
    );
    await _notifRef(userId).add(notif.toFirestore());
  }

  // ── Order notification triggers ───────────────────────────────────────────

  Future<void> notifyOrderPlaced(
      {required String userId, required String orderId, required String orderNumber}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderPlaced,
      title: 'Order Placed! 🎉',
      body: 'Your order $orderNumber has been placed. We\'ll confirm it shortly.',
      orderId: orderId,
    );
  }

  Future<void> notifyOrderConfirmed(
      {required String userId, required String orderId, required String orderNumber}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderConfirmed,
      title: 'Order Confirmed ✅',
      body: 'Your order $orderNumber has been confirmed by the baker!',
      orderId: orderId,
    );
  }

  Future<void> notifyOrderInProgress(
      {required String userId, required String orderId, required String orderNumber}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderInProgress,
      title: 'Being Prepared 🍰',
      body: 'Your order $orderNumber is being baked with love!',
      orderId: orderId,
    );
  }

  Future<void> notifyOrderReady(
      {required String userId, required String orderId, required String orderNumber}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderReady,
      title: 'Ready! 📦',
      body: 'Your order $orderNumber is ready for pickup/delivery.',
      orderId: orderId,
    );
  }

  Future<void> notifyOrderOutForDelivery(
      {required String userId, required String orderId, required String orderNumber}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderOutForDelivery,
      title: 'Out for Delivery 🚗',
      body: 'Your order $orderNumber is on its way to you!',
      orderId: orderId,
    );
  }

  Future<void> notifyOrderDelivered(
      {required String userId, required String orderId, required String orderNumber}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderDelivered,
      title: 'Delivered! 🎂',
      body: 'Your order $orderNumber has been delivered. Enjoy! Don\'t forget to leave a review.',
      orderId: orderId,
    );
  }

  Future<void> notifyOrderCancelled(
      {required String userId,
        required String orderId,
        required String orderNumber,
        String? reason}) async {
    await _send(
      userId: userId,
      type: NotificationType.orderCancelled,
      title: 'Order Cancelled',
      body: reason != null
          ? 'Order $orderNumber was cancelled. Reason: $reason'
          : 'Your order $orderNumber has been cancelled.',
      orderId: orderId,
    );
  }

  Future<void> notifyRefundProcessed(
      {required String userId,
        required String orderId,
        required double amount}) async {
    await _send(
      userId: userId,
      type: NotificationType.refundProcessed,
      title: 'Refund Processed 💸',
      body: '₹${amount.toStringAsFixed(0)} refund has been initiated for your order.',
      orderId: orderId,
    );
  }

  // ── Baker notification ────────────────────────────────────────────────────

  Future<void> notifyBakerNewOrder({
    required String bakerUserId,
    required String orderId,
    required String orderNumber,
    required String customerName,
    required double totalAmount,
  }) async {
    await _send(
      userId: bakerUserId,
      type: NotificationType.orderPlaced,
      title: 'New Order Received! 🛎️',
      body:
      '$customerName placed order $orderNumber for ₹${totalAmount.toStringAsFixed(0)}. Please confirm.',
      orderId: orderId,
    );
  }

  // ── Promo / loyalty notifications ─────────────────────────────────────────

  Future<void> notifyPromoAvailable({
    required String userId,
    required String title,
    required String body,
    String? productId,
  }) async {
    await _send(
      userId: userId,
      type: NotificationType.offerAlert,
      title: title,
      body: body,
      productId: productId,
    );
  }

  Future<void> notifyLoyaltyPointsAdded({
    required String userId,
    required int points,
    required String orderId,
  }) async {
    await _send(
      userId: userId,
      type: NotificationType.loyaltyPointsAdded,
      title: 'Points Earned! ⭐',
      body: 'You earned $points loyalty points for your order.',
      orderId: orderId,
    );
  }

  Future<void> notifyReviewRequest({
    required String userId,
    required String orderId,
    required String productId,
    required String productName,
  }) async {
    await _send(
      userId: userId,
      type: NotificationType.reviewRequest,
      title: 'How was your order? 🌟',
      body: 'Please take a moment to review $productName.',
      orderId: orderId,
      productId: productId,
    );
  }
}