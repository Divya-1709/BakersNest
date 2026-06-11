// =============================================================================
// APP CONSTANTS
// Place at: lib/constants/app_constants.dart
// =============================================================================

class AppConstants {
  AppConstants._();

  // ── App Info ───────────────────────────────────────────────────────────────
  static const String appName       = "Baker's Nest";
  static const String appVersion    = '1.0.0';
  static const String appTagline    = 'Fresh from the oven to your doorstep';

  // ── Baker PIN ──────────────────────────────────────────────────────────────
  static const String bakerPin      = '2580';

  // ── Firestore Collection Names ─────────────────────────────────────────────
  static const String colUsers      = 'users';
  static const String colProducts   = 'products';
  static const String colCategories = 'categories';
  static const String colOrders     = 'orders';
  static const String colCart       = 'cart';
  static const String colReviews    = 'reviews';
  static const String colCoupons    = 'coupons';
  static const String colNotifications = 'notifications';
  static const String colSettings   = 'baker_settings';
  static const String colAddresses  = 'addresses';

  // ── Firestore Document IDs ─────────────────────────────────────────────────
  static const String docBakerSettings = 'config';

  // ── Firebase Storage Paths ─────────────────────────────────────────────────
  static const String storageProducts  = 'products';
  static const String storageProfiles  = 'profiles';
  static const String storageReviews   = 'reviews';

  // ── Pricing & Delivery ─────────────────────────────────────────────────────
  static const double deliveryCharge       = 40.0;
  static const double freeDeliveryAbove    = 500.0;
  static const double minimumOrderValue    = 150.0;
  static const double taxPercent          = 5.0;   // GST %
  static const double loyaltyPointsPerRupee = 1.0; // 1 pt per ₹1 spent
  static const double loyaltyPointValue   = 0.5;   // 1 pt = ₹0.50

  // ── Order Settings ─────────────────────────────────────────────────────────
  /// Minimum hours in advance a customer must place an order.
  static const int advanceOrderHours      = 24;
  /// Maximum days ahead a customer can schedule delivery.
  static const int maxScheduleDaysAhead   = 14;
  /// Auto-cancel pending orders after this many hours of no baker response.
  static const int autoCancelHours        = 4;

  // ── Cart ───────────────────────────────────────────────────────────────────
  static const int maxCartItems           = 20;
  static const int maxQuantityPerItem     = 10;

  // ── Product ────────────────────────────────────────────────────────────────
  static const int maxProductImages       = 5;
  static const int maxCakeMessageLength   = 60;
  static const int maxProductNameLength   = 80;
  static const int maxProductDescLength   = 500;

  // ── Coupon ─────────────────────────────────────────────────────────────────
  static const int couponCodeMaxLength    = 16;

  // ── Pagination ─────────────────────────────────────────────────────────────
  static const int pageSize               = 20;
  static const int homeFeaturedLimit      = 8;
  static const int homeBestSellerLimit    = 8;
  static const int homeNewArrivalLimit    = 6;

  // ── Timeouts & Intervals ───────────────────────────────────────────────────
  static const Duration orderTrackingPollInterval = Duration(seconds: 10);
  static const Duration snackBarDuration          = Duration(seconds: 3);
  static const Duration splashDuration            = Duration(seconds: 2);

  // ── Regex ──────────────────────────────────────────────────────────────────
  static const String emailRegex =
      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$';
  static const String phoneRegex = r'^[6-9]\d{9}$'; // Indian mobile numbers
  static const String pinRegex   = r'^\d{4}$';

  // ── Supported Payment Methods ──────────────────────────────────────────────
  static const List<String> paymentMethods = ['COD', 'UPI', 'Card'];

  // ── Order Status Labels ────────────────────────────────────────────────────
  static const Map<String, String> orderStatusLabels = {
    'pending'         : 'Pending',
    'confirmed'       : 'Confirmed',
    'inProgress'      : 'Preparing',
    'readyForPickup'  : 'Ready',
    'outForDelivery'  : 'Out for Delivery',
    'delivered'       : 'Delivered',
    'cancelled'       : 'Cancelled',
    'refundInitiated' : 'Refund Initiated',
    'refunded'        : 'Refunded',
  };

  // ── Time Slots ─────────────────────────────────────────────────────────────
  static const List<String> deliveryTimeSlots = [
    '9:00 AM – 11:00 AM',
    '11:00 AM – 1:00 PM',
    '1:00 PM – 3:00 PM',
    '3:00 PM – 5:00 PM',
    '5:00 PM – 7:00 PM',
    '7:00 PM – 9:00 PM',
  ];

  // ── Cancellation Reasons ───────────────────────────────────────────────────
  static const List<String> cancellationReasons = [
    'Changed my mind',
    'Ordered by mistake',
    'Delivery date not suitable',
    'Found a better option',
    'Other',
  ];

  // ── Baker Rejection Reasons ────────────────────────────────────────────────
  static const List<String> rejectionReasons = [
    'Out of stock',
    'Unable to deliver on requested date',
    'Ingredients unavailable',
    'Shop closed',
    'Other',
  ];

  // ── Default Address Labels ─────────────────────────────────────────────────
  static const List<String> addressLabels = ['Home', 'Work', 'Other'];

  // ── Social / Support Links ─────────────────────────────────────────────────
  static const String supportEmail     = 'support@bakersnest.in';
  static const String privacyPolicyUrl = 'https://bakersnest.in/privacy';
  static const String termsUrl         = 'https://bakersnest.in/terms';
}