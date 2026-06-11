// =============================================================================
// VALIDATORS
// Pure functions — no Flutter/Firebase dependencies.
// Place at: lib/utils/validators.dart
// =============================================================================

import '../constants/app_constants.dart';

class Validators {
  Validators._();

  // ── Email ──────────────────────────────────────────────────────────────────
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final clean = value.trim();
    final regex = RegExp(AppConstants.emailRegex);
    if (!regex.hasMatch(clean)) return 'Enter a valid email address';
    return null;
  }

  // ── Password ───────────────────────────────────────────────────────────────
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    if (value.length > 64) return 'Password is too long';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final base = password(value);
    if (base != null) return base;
    if (value != original) return 'Passwords do not match';
    return null;
  }

  // ── Name ───────────────────────────────────────────────────────────────────
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Name is required';
    final clean = value.trim();
    if (clean.length < 2) return 'Name must be at least 2 characters';
    if (clean.length > 60) return 'Name is too long';
    final regex = RegExp(r"^[a-zA-Z\s'\-]+$");
    if (!regex.hasMatch(clean)) return 'Name contains invalid characters';
    return null;
  }

  // ── Phone ──────────────────────────────────────────────────────────────────
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone number is required';
    final clean = value.trim().replaceAll(RegExp(r'\s+'), '');
    final regex = RegExp(AppConstants.phoneRegex);
    if (!regex.hasMatch(clean)) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }

  /// Optional phone — allows empty.
  static String? phoneOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return phone(value);
  }

  // ── PIN ────────────────────────────────────────────────────────────────────
  static String? pin(String? value) {
    if (value == null || value.isEmpty) return 'PIN is required';
    final regex = RegExp(AppConstants.pinRegex);
    if (!regex.hasMatch(value)) return 'PIN must be exactly 4 digits';
    return null;
  }

  // ── Required field ─────────────────────────────────────────────────────────
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  // ── Product name ───────────────────────────────────────────────────────────
  static String? productName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Product name is required';
    if (value.trim().length < 2) return 'Name is too short';
    if (value.trim().length > AppConstants.maxProductNameLength) {
      return 'Name must be under ${AppConstants.maxProductNameLength} characters';
    }
    return null;
  }

  // ── Product description ────────────────────────────────────────────────────
  static String? productDescription(String? value) {
    if (value == null || value.trim().isEmpty) return 'Description is required';
    if (value.trim().length < 10) return 'Description is too short';
    if (value.trim().length > AppConstants.maxProductDescLength) {
      return 'Description must be under ${AppConstants.maxProductDescLength} characters';
    }
    return null;
  }

  // ── Price ──────────────────────────────────────────────────────────────────
  static String? price(String? value, {double min = 1, double max = 99999}) {
    if (value == null || value.trim().isEmpty) return 'Price is required';
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid price';
    if (parsed < min) return 'Price must be at least ₹${min.toInt()}';
    if (parsed > max) return 'Price cannot exceed ₹${max.toInt()}';
    return null;
  }

  static String? priceOptional(String? value,
      {double min = 0, double max = 99999}) {
    if (value == null || value.trim().isEmpty) return null;
    return price(value, min: min, max: max);
  }

  // ── Quantity ───────────────────────────────────────────────────────────────
  static String? quantity(String? value, {int min = 1, int max = 999}) {
    if (value == null || value.trim().isEmpty) return 'Quantity is required';
    final parsed = int.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid quantity';
    if (parsed < min) return 'Minimum is $min';
    if (parsed > max) return 'Maximum is $max';
    return null;
  }

  // ── Cake message ───────────────────────────────────────────────────────────
  static String? cakeMessage(String? value) {
    if (value == null || value.isEmpty) return null; // optional
    if (value.length > AppConstants.maxCakeMessageLength) {
      return 'Message must be under ${AppConstants.maxCakeMessageLength} characters';
    }
    return null;
  }

  // ── Coupon code ────────────────────────────────────────────────────────────
  static String? couponCode(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a coupon code';
    final clean = value.trim().toUpperCase();
    if (clean.length < 3) return 'Code is too short';
    if (clean.length > AppConstants.couponCodeMaxLength) {
      return 'Code is too long';
    }
    final regex = RegExp(r'^[A-Z0-9]+$');
    if (!regex.hasMatch(clean)) return 'Code can only contain letters and numbers';
    return null;
  }

  // ── Address fields ─────────────────────────────────────────────────────────
  static String? addressLine(String? value) {
    if (value == null || value.trim().isEmpty) return 'Address is required';
    if (value.trim().length < 5) return 'Enter a complete address';
    if (value.trim().length > 200) return 'Address is too long';
    return null;
  }

  static String? city(String? value) {
    if (value == null || value.trim().isEmpty) return 'City is required';
    if (value.trim().length < 2) return 'Enter a valid city name';
    return null;
  }

  static String? pincode(String? value) {
    if (value == null || value.trim().isEmpty) return 'Pincode is required';
    final regex = RegExp(r'^\d{6}$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid 6-digit pincode';
    return null;
  }

  // ── UPI ID ─────────────────────────────────────────────────────────────────
  static String? upiId(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    final regex = RegExp(r'^[a-zA-Z0-9._\-]+@[a-zA-Z]+$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid UPI ID (e.g. name@upi)';
    return null;
  }

  // ── URL ────────────────────────────────────────────────────────────────────
  static String? url(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    final regex = RegExp(
        r'^(https?:\/\/)?(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid URL';
    return null;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// Returns true if [value] is a valid Indian mobile number.
  static bool isValidPhone(String value) => phone(value) == null;

  /// Returns true if [value] is a valid email.
  static bool isValidEmail(String value) => email(value) == null;

  /// Sanitises price input — removes non-numeric except dot.
  static String sanitisePrice(String value) =>
      value.replaceAll(RegExp(r'[^\d.]'), '');

  /// Strips leading/trailing whitespace and collapses internal spaces.
  static String cleanName(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');
}