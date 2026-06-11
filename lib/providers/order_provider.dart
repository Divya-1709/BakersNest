// ─────────────────────────────────────────────────────────────────────────────
// Order Provider — FIXED
// Matches OrderService method signatures and OrderModel enum values exactly.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../models/cart_item_model.dart';
import '../models/other_models.dart';
import '../models/user_model.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  final OrderService _orderService = OrderService();

  // ── State ──────────────────────────────────────────────────────────────────
  List<OrderModel> _customerOrders = [];
  List<OrderModel> _activeOrders = [];
  List<OrderModel> _bakerOrders = [];
  List<OrderModel> _todaysOrders = [];
  OrderModel? _selectedOrder;
  EarningsSummary? _earningsSummary;

  bool _isLoading = false;
  bool _isPlacingOrder = false;
  String? _errorMessage;
  String? _successMessage;

  // ── Stream subscriptions ───────────────────────────────────────────────────
  StreamSubscription? _customerOrdersSub;
  StreamSubscription? _activeOrdersSub;
  StreamSubscription? _bakerOrdersSub;
  StreamSubscription? _todaysOrdersSub;

  // ── Getters ────────────────────────────────────────────────────────────────
  List<OrderModel> get customerOrders => _customerOrders;
  List<OrderModel> get activeOrders => _activeOrders;
  List<OrderModel> get bakerOrders => _bakerOrders;
  List<OrderModel> get todaysOrders => _todaysOrders;
  OrderModel? get selectedOrder => _selectedOrder;
  EarningsSummary? get earningsSummary => _earningsSummary;
  bool get isLoading => _isLoading;
  bool get isPlacingOrder => _isPlacingOrder;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  // Baker dashboard badge counts — using actual OrderStatus enum values
  int get pendingCount =>
      _bakerOrders.where((o) => o.status == OrderStatus.pending).length;
  int get confirmedCount =>
      _bakerOrders.where((o) => o.status == OrderStatus.confirmed).length;
  // inProgress (not 'preparing') — matches order_model.dart enum
  int get preparingCount =>
      _bakerOrders.where((o) => o.status == OrderStatus.inProgress).length;
  // readyForPickup (not 'ready') — matches order_model.dart enum
  int get readyCount =>
      _bakerOrders
          .where((o) => o.status == OrderStatus.readyForPickup)
          .length;

  // ── Customer: init order streams ───────────────────────────────────────────
  void initCustomerOrders(String customerId) {
    _customerOrdersSub?.cancel();
    _activeOrdersSub?.cancel();

    _customerOrdersSub =
        _orderService.getCustomerOrdersStream(customerId).listen((orders) {
          _customerOrders = orders;
          notifyListeners();
        });

    _activeOrdersSub =
        _orderService.getActiveOrdersStream(customerId).listen((orders) {
          _activeOrders = orders;
          notifyListeners();
        });
  }

  // ── Baker: init order streams ──────────────────────────────────────────────
  void initBakerOrders() {
    _bakerOrdersSub?.cancel();
    _todaysOrdersSub?.cancel();

    _bakerOrdersSub =
        _orderService.getAllOrdersForBakerStream().listen((orders) {
          _bakerOrders = orders;
          notifyListeners();
        });

    _todaysOrdersSub =
        _orderService.getTodaysOrdersStream().listen((orders) {
          _todaysOrders = orders;
          notifyListeners();
        });
  }

  // ── Place order ────────────────────────────────────────────────────────────
  // Matches OrderService.placeOrder() signature exactly.
  Future<String?> placeOrder({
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
    _isPlacingOrder = true;
    _clearMessages();
    notifyListeners();

    final result = await _orderService.placeOrder(
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      items: items,
      subtotal: subtotal,
      deliveryCharge: deliveryCharge,
      discountAmount: discountAmount,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      deliveryType: deliveryType,
      requestedDeliveryDate: requestedDeliveryDate,
      deliveryAddress: deliveryAddress,
      couponCode: couponCode,
      couponId: couponId,
      deliveryTimeSlot: deliveryTimeSlot,
      loyaltyPointsUsed: loyaltyPointsUsed,
      loyaltyPointsDiscount: loyaltyPointsDiscount,
    );

    _isPlacingOrder = false;

    if (result.success) {
      _successMessage = 'Order placed successfully!';
      notifyListeners();
      return result.orderId;
    } else {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return null;
    }
  }

  // ── Select order ───────────────────────────────────────────────────────────
  void selectOrder(OrderModel order) {
    _selectedOrder = order;
    notifyListeners();
  }

  void clearSelectedOrder() {
    _selectedOrder = null;
    notifyListeners();
  }

  // ── Baker: update order status ─────────────────────────────────────────────
  // OrderService.updateOrderStatus returns bool directly (not a result object)
  Future<bool> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? note,
    String? estimatedReadyTime,
  }) async {
    _clearMessages();

    final success = await _orderService.updateOrderStatus(
      orderId: orderId,
      newStatus: newStatus,
      note: note,
      estimatedReadyTime: estimatedReadyTime,
    );

    if (success) {
      _successMessage = 'Order status updated.';
    } else {
      _errorMessage = 'Failed to update order status.';
    }
    notifyListeners();
    return success;
  }

  // ── Customer: cancel order ─────────────────────────────────────────────────
  // OrderService.cancelOrder requires cancelledBy param
  Future<bool> cancelOrder({
    required String orderId,
    required String reason,
    String cancelledBy = 'customer',
  }) async {
    _setLoading(true);
    _clearMessages();

    final result = await _orderService.cancelOrder(
      orderId: orderId,
      cancelledBy: cancelledBy,
      reason: reason,
    );

    _setLoading(false);

    if (result.success) {
      _successMessage = 'Order cancelled successfully.';
    } else {
      _errorMessage = result.errorMessage;
    }
    notifyListeners();
    return result.success;
  }

  // ── Customer: submit review ────────────────────────────────────────────────
  // OrderService.submitReview uses customerId, reviewText, imageUrls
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
    _setLoading(true);
    _clearMessages();

    final success = await _orderService.submitReview(
      orderId: orderId,
      productId: productId,
      customerId: customerId,
      customerName: customerName,
      rating: rating,
      reviewText: reviewText,
      imageUrls: imageUrls,
      customerAvatarUrl: customerAvatarUrl,
    );

    _setLoading(false);

    if (success) {
      _successMessage = 'Review submitted. Thank you!';
    } else {
      _errorMessage = 'Failed to submit review.';
    }
    notifyListeners();
    return success;
  }

  // ── Baker: earnings summary ────────────────────────────────────────────────
  Future<void> loadEarningsSummary() async {
    _setLoading(true);
    _earningsSummary = await _orderService.getEarningsSummary();
    _setLoading(false);
  }

  // ── Filter by status ───────────────────────────────────────────────────────
  List<OrderModel> getOrdersByStatus(OrderStatus status) {
    return _bakerOrders.where((o) => o.status == status).toList();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearSuccess() {
    _successMessage = null;
    notifyListeners();
  }

  // ── Cleanup ────────────────────────────────────────────────────────────────
  void disposeCustomerStreams() {
    _customerOrdersSub?.cancel();
    _activeOrdersSub?.cancel();
  }

  void disposeBakerStreams() {
    _bakerOrdersSub?.cancel();
    _todaysOrdersSub?.cancel();
  }

  @override
  void dispose() {
    _customerOrdersSub?.cancel();
    _activeOrdersSub?.cancel();
    _bakerOrdersSub?.cancel();
    _todaysOrdersSub?.cancel();
    super.dispose();
  }
}