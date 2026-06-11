// ─────────────────────────────────────────────────────────────────────────────
// Cart Item Model
// Covers: product snapshot, chosen variant, selected addons,
//         custom message, quantity, delivery date selection
// ─────────────────────────────────────────────────────────────────────────────

import 'product_model.dart';

class CartItemAddon {
  final String addonId;
  final String addonName;
  final double price;

  const CartItemAddon({
    required this.addonId,
    required this.addonName,
    required this.price,
  });

  factory CartItemAddon.fromMap(Map<String, dynamic> map) {
    return CartItemAddon(
      addonId: map['addonId'] ?? '',
      addonName: map['addonName'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'addonId': addonId,
    'addonName': addonName,
    'price': price,
  };
}

class CartItemModel {
  final String cartItemId; // local unique ID (uuid)
  final String productId;

  // Snapshot of product info at time of adding to cart
  // (so price changes after adding don't silently affect cart)
  final String productName;
  final String productThumbnailUrl;
  final String categoryName;

  // Chosen variant (null if product has no variants)
  final String? variantId;
  final String? variantLabel; // "500g", "1 kg"
  final double unitPrice; // effective price of chosen variant or base price

  // Selected addons
  final List<CartItemAddon> selectedAddons;

  // Customisation
  final String? customMessage; // "Happy Birthday Priya!"
  final String? chosenFlavour; // "Red Velvet"

  // Quantity
  final int quantity;

  // Requested delivery / pickup date
  final DateTime? requestedDeliveryDate;

  // Special instructions (free text from customer)
  final String? specialInstructions;

  const CartItemModel({
    required this.cartItemId,
    required this.productId,
    required this.productName,
    this.productThumbnailUrl = '',
    this.categoryName = '',
    this.variantId,
    this.variantLabel,
    required this.unitPrice,
    this.selectedAddons = const [],
    this.customMessage,
    this.chosenFlavour,
    this.quantity = 1,
    this.requestedDeliveryDate,
    this.specialInstructions,
  });

  // Total for this line: (unitPrice + addons) × qty
  double get lineTotal {
    final addonTotal =
    selectedAddons.fold(0.0, (sum, a) => sum + a.price);
    return (unitPrice + addonTotal) * quantity;
  }

  double get addonTotal =>
      selectedAddons.fold(0.0, (sum, a) => sum + a.price);

  factory CartItemModel.fromProduct({
    required String cartItemId,
    required ProductModel product,
    ProductVariant? variant,
    List<CartItemAddon> addons = const [],
    String? customMessage,
    String? chosenFlavour,
    int quantity = 1,
    DateTime? requestedDeliveryDate,
    String? specialInstructions,
  }) {
    return CartItemModel(
      cartItemId: cartItemId,
      productId: product.id,
      productName: product.name,
      productThumbnailUrl: product.thumbnailUrl ?? '',
      categoryName: product.categoryName,
      variantId: variant?.id,
      variantLabel: variant?.label,
      unitPrice: variant?.effectivePrice ?? product.displayPrice,
      selectedAddons: addons,
      customMessage: customMessage,
      chosenFlavour: chosenFlavour,
      quantity: quantity,
      requestedDeliveryDate: requestedDeliveryDate,
      specialInstructions: specialInstructions,
    );
  }

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      cartItemId: map['cartItemId'] ?? '',
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      productThumbnailUrl: map['productThumbnailUrl'] ?? '',
      categoryName: map['categoryName'] ?? '',
      variantId: map['variantId'],
      variantLabel: map['variantLabel'],
      unitPrice: (map['unitPrice'] ?? 0).toDouble(),
      selectedAddons: (map['selectedAddons'] as List<dynamic>? ?? [])
          .map((a) => CartItemAddon.fromMap(a as Map<String, dynamic>))
          .toList(),
      customMessage: map['customMessage'],
      chosenFlavour: map['chosenFlavour'],
      quantity: map['quantity'] ?? 1,
      requestedDeliveryDate: map['requestedDeliveryDate'] != null
          ? DateTime.parse(map['requestedDeliveryDate'])
          : null,
      specialInstructions: map['specialInstructions'],
    );
  }

  Map<String, dynamic> toMap() => {
    'cartItemId': cartItemId,
    'productId': productId,
    'productName': productName,
    'productThumbnailUrl': productThumbnailUrl,
    'categoryName': categoryName,
    'variantId': variantId,
    'variantLabel': variantLabel,
    'unitPrice': unitPrice,
    'selectedAddons': selectedAddons.map((a) => a.toMap()).toList(),
    'customMessage': customMessage,
    'chosenFlavour': chosenFlavour,
    'quantity': quantity,
    'requestedDeliveryDate':
    requestedDeliveryDate?.toIso8601String(),
    'specialInstructions': specialInstructions,
  };

  CartItemModel copyWith({
    int? quantity,
    String? customMessage,
    String? chosenFlavour,
    List<CartItemAddon>? selectedAddons,
    DateTime? requestedDeliveryDate,
    String? specialInstructions,
  }) {
    return CartItemModel(
      cartItemId: cartItemId,
      productId: productId,
      productName: productName,
      productThumbnailUrl: productThumbnailUrl,
      categoryName: categoryName,
      variantId: variantId,
      variantLabel: variantLabel,
      unitPrice: unitPrice,
      selectedAddons: selectedAddons ?? this.selectedAddons,
      customMessage: customMessage ?? this.customMessage,
      chosenFlavour: chosenFlavour ?? this.chosenFlavour,
      quantity: quantity ?? this.quantity,
      requestedDeliveryDate:
      requestedDeliveryDate ?? this.requestedDeliveryDate,
      specialInstructions:
      specialInstructions ?? this.specialInstructions,
    );
  }
}