// ─────────────────────────────────────────────────────────────────────────────
// Cart Provider — IMPROVED
// Includes Merging Logic to prevent duplicate rows for the same product/variant.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';
import '../models/other_models.dart';
import '../services/order_service.dart';

class CartProvider extends ChangeNotifier {
  final OrderService _orderService = OrderService();

  List<CartItemModel> _items = [];
  CouponModel? _appliedCoupon;
  double _discountAmount = 0.0;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription? _cartSubscription;

  // ── Getters ────────────────────────────────────────────────────────────────
  List<CartItemModel> get items => _items;
  CouponModel? get appliedCoupon => _appliedCoupon;
  double get discountAmount => _discountAmount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  // CartItemModel uses lineTotal not totalPrice
  double get subtotal =>
      _items.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get deliveryCharge {
    if (subtotal == 0) return 0.0;
    return subtotal >= 500 ? 0.0 : 50.0;
  }

  double get total => subtotal + deliveryCharge - _discountAmount;
  double get savings => _discountAmount;

  // ── Init cart stream ───────────────────────────────────────────────────────
  void initCart(String userId) {
    if (userId.isEmpty) return;
    
    _cartSubscription?.cancel();
    _cartSubscription =
        _orderService.getCartStream(userId).listen((cartItems) {
          _items = cartItems;
          debugPrint('CartProvider: Syncing ${_items.length} items from Firestore');
          notifyListeners();
        }, onError: (e) {
          debugPrint('CartProvider: Stream error: $e');
        });
  }

  // ── Dispose ────────────────────────────────────────────────────────────────
  void disposeCart() {
    _cartSubscription?.cancel();
    _cartSubscription = null;
    _items = [];
    _appliedCoupon = null;
    _discountAmount = 0.0;
    notifyListeners();
  }

  // ── Add item to cart ───────────────────────────────────────────────────────
  // Improved with Merging Logic: If identical product/variant exists, increment quantity.
  Future<bool> addToCart({
    required String userId,
    required ProductModel product,
    ProductVariant? variant,
    List<CartItemAddon> addons = const [],
    String? customMessage,
    String? chosenFlavour,
    int quantity = 1,
    DateTime? requestedDeliveryDate,
    String? specialInstructions,
  }) async {
    _clearError();

    try {
      // 1. Check if an identical item already exists in the cart to merge.
      // Identity is based on: Product ID + Variant ID + Flavour + Message.
      // (Addons usually require a new line item unless identical, but for quick add we merge basic items)
      final existingItem = _items.cast<CartItemModel?>().firstWhere(
        (item) => 
            item?.productId == product.id &&
            item?.variantId == variant?.id &&
            item?.chosenFlavour == chosenFlavour &&
            item?.customMessage == customMessage &&
            (item?.selectedAddons.length ?? 0) == addons.length,
        orElse: () => null,
      );

      if (existingItem != null) {
        await updateQuantity(
          userId: userId,
          cartItemId: existingItem.cartItemId,
          quantity: existingItem.quantity + quantity,
        );
        return true;
      }

      // 2. Otherwise create a new item
      final cartItemId =
          '${product.id}_${variant?.id ?? 'base'}_${DateTime.now().millisecondsSinceEpoch}';

      final cartItem = CartItemModel.fromProduct(
        cartItemId: cartItemId,
        product: product,
        variant: variant,
        addons: addons,
        customMessage: customMessage,
        chosenFlavour: chosenFlavour,
        quantity: quantity,
        requestedDeliveryDate: requestedDeliveryDate,
        specialInstructions: specialInstructions,
      );

      await _orderService.addToCart(userId, cartItem);
      return true;
    } catch (e) {
      debugPrint('CartProvider: Error in addToCart: $e');
      _errorMessage = 'Failed to add item. Please try again.';
      notifyListeners();
      return false;
    }
  }

  // ── Update quantity ────────────────────────────────────────────────────────
  Future<void> updateQuantity({
    required String userId,
    required String cartItemId,
    required int quantity,
  }) async {
    try {
      await _orderService.updateCartItemQty(userId, cartItemId, quantity);
    } catch (e) {
      debugPrint('CartProvider: Error updating quantity: $e');
    }
  }

  // ── Remove item ────────────────────────────────────────────────────────────
  Future<void> removeItem({
    required String userId,
    required String cartItemId,
  }) async {
    try {
      await _orderService.updateCartItemQty(userId, cartItemId, 0);
    } catch (e) {
      debugPrint('CartProvider: Error removing item: $e');
    }
  }

  // ── Clear cart ─────────────────────────────────────────────────────────────
  Future<void> clearCart(String userId) async {
    try {
      await _orderService.clearCart(userId);
      _appliedCoupon = null;
      _discountAmount = 0.0;
      notifyListeners();
    } catch (e) {
      debugPrint('CartProvider: Error clearing cart: $e');
    }
  }

  // ── Apply coupon ───────────────────────────────────────────────────────────
  Future<String?> applyPromoCode({
    required String userId,
    required String code,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final result = await _orderService.validateCoupon(
        code: code,
        userId: userId,
        cartTotal: subtotal,
      );

      _setLoading(false);

      if (result.success && result.coupon != null) {
        _appliedCoupon = result.coupon;
        _discountAmount = result.discountAmount;
        notifyListeners();
        return null;
      } else {
        _errorMessage = result.errorMessage;
        notifyListeners();
        return result.errorMessage;
      }
    } catch (e) {
      _setLoading(false);
      _errorMessage = 'System error validating coupon.';
      notifyListeners();
      return _errorMessage;
    }
  }

  // ── Remove coupon ──────────────────────────────────────────────────────────
  void removePromoCode() {
    _appliedCoupon = null;
    _discountAmount = 0.0;
    notifyListeners();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  bool isInCart(String productId) =>
      _items.any((item) => item.productId == productId);

  int getProductQuantity(String productId) {
    final matching = _items.where((item) => item.productId == productId);
    if (matching.isEmpty) return 0;
    return matching.fold(0, (sum, item) => sum + item.quantity);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _cartSubscription?.cancel();
    super.dispose();
  }
}