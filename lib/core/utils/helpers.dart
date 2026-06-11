// =============================================================================
// HELPERS
// Pure utility functions — date, price, string, order, device helpers.
// No Firebase dependencies.
// Place at: lib/utils/helpers.dart
// =============================================================================

import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

// =============================================================================
// DATE & TIME HELPERS
// =============================================================================

class DateHelpers {
  DateHelpers._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _fullMonths = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const _weekdays = [
    'Monday', 'Tuesday', 'Wednesday',
    'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  static const _shortWeekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  // ── Format: "25 Mar 2026" ──────────────────────────────────────────────────
  static String formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  // ── Format: "25 March 2026" ────────────────────────────────────────────────
  static String formatDateFull(DateTime d) =>
      '${d.day} ${_fullMonths[d.month - 1]} ${d.year}';

  // ── Format: "25 Mar" ───────────────────────────────────────────────────────
  static String formatDateShort(DateTime d) =>
      '${d.day} ${_months[d.month - 1]}';

  // ── Format: "09:30 AM" ─────────────────────────────────────────────────────
  static String formatTime(DateTime d) {
    final hour = d.hour == 0
        ? 12
        : d.hour > 12
        ? d.hour - 12
        : d.hour;
    final min = d.minute.toString().padLeft(2, '0');
    final period = d.hour < 12 ? 'AM' : 'PM';
    return '$hour:$min $period';
  }

  // ── Format: "Today, 9:30 AM" / "25 Mar, 9:30 AM" ──────────────────────────
  static String formatDateTime(DateTime d) {
    final now = DateTime.now();
    if (_isSameDay(d, now)) return 'Today, ${formatTime(d)}';
    if (_isSameDay(d, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday, ${formatTime(d)}';
    }
    return '${formatDateShort(d)}, ${formatTime(d)}';
  }

  // ── Format: "Today" / "Tomorrow" / "Wed, 26 Mar" ──────────────────────────
  static String formatRelativeDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 1 && diff < 7) {
      return '${_shortWeekdays[d.weekday - 1]}, ${formatDateShort(d)}';
    }
    return formatDateShort(d);
  }

  // ── "2 hours ago" / "just now" ────────────────────────────────────────────
  static String timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min${diff.inMinutes == 1 ? '' : 's'} ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} hr${diff.inHours == 1 ? '' : 's'} ago';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
    }
    return formatDateShort(d);
  }

  // ── Delivery window: "Wed, 26 Mar · 11 AM – 1 PM" ────────────────────────
  static String formatDeliveryWindow(DateTime date, String timeSlot) =>
      '${_shortWeekdays[date.weekday - 1]}, ${formatDateShort(date)} · $timeSlot';

  // ── List of selectable delivery dates starting from tomorrow ──────────────
  static List<DateTime> getSelectableDates({int advanceDays = 1}) {
    final dates = <DateTime>[];
    final now = DateTime.now();
    for (int i = advanceDays; i <= AppConstants.maxScheduleDaysAhead; i++) {
      dates.add(DateTime(now.year, now.month, now.day + i));
    }
    return dates;
  }

  // ── Weekday name: "Monday" ─────────────────────────────────────────────────
  static String weekdayName(int weekday) => _weekdays[weekday - 1];
  static String weekdayShort(int weekday) => _shortWeekdays[weekday - 1];

  // ── Is the baker's shop open right now? ────────────────────────────────────
  static bool isWithinHours(TimeOfDay open, TimeOfDay close) {
    final now = TimeOfDay.now();
    final nowMins = now.hour * 60 + now.minute;
    final openMins = open.hour * 60 + open.minute;
    final closeMins = close.hour * 60 + close.minute;
    return nowMins >= openMins && nowMins < closeMins;
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// =============================================================================
// PRICE HELPERS
// =============================================================================

class PriceHelpers {
  PriceHelpers._();

  // ── "₹250" ────────────────────────────────────────────────────────────────
  static String format(double amount) => '₹${amount.toInt()}';

  // ── "₹1,250" (with comma separator) ──────────────────────────────────────
  static String formatWithComma(double amount) {
    final int val = amount.toInt();
    if (val < 1000) return '₹$val';
    final str = val.toString();
    final result = StringBuffer('₹');
    final rem = str.length % 2 == 0 ? 2 : str.length % 2 == 1 ? 1 : 3;
    result.write(str.substring(0, rem));
    for (int i = rem; i < str.length; i += 2) {
      result.write(',');
      result.write(str.substring(i, i + 2));
    }
    return result.toString();
  }

  // ── Delivery charge based on subtotal ─────────────────────────────────────
  static double deliveryCharge(double subtotal) =>
      subtotal >= AppConstants.freeDeliveryAbove
          ? 0.0
          : AppConstants.deliveryCharge;

  // ── Amount needed for free delivery ───────────────────────────────────────
  static double amountForFreeDelivery(double subtotal) {
    final needed = AppConstants.freeDeliveryAbove - subtotal;
    return needed < 0 ? 0 : needed;
  }

  // ── Tax amount from subtotal ───────────────────────────────────────────────
  static double taxAmount(double subtotal) =>
      (subtotal * AppConstants.taxPercent) / 100;

  // ── Loyalty points earned for an order ────────────────────────────────────
  static int loyaltyPointsEarned(double orderTotal) =>
      (orderTotal * AppConstants.loyaltyPointsPerRupee).toInt();

  // ── Rupee value of loyalty points ─────────────────────────────────────────
  static double loyaltyPointsValue(int points) =>
      points * AppConstants.loyaltyPointValue;

  // ── Discount amount from percent ──────────────────────────────────────────
  static double discountAmount(double price, double discountPercent) =>
      (price * discountPercent) / 100;

  // ── Display price after discount ──────────────────────────────────────────
  static double discountedPrice(double price, double discountPercent) =>
      price - discountAmount(price, discountPercent);

  // ── Parse price string safely ─────────────────────────────────────────────
  static double parse(String value, {double fallback = 0}) =>
      double.tryParse(value.trim()) ?? fallback;

  // ── Is valid price string ─────────────────────────────────────────────────
  static bool isValid(String value) {
    final parsed = double.tryParse(value.trim());
    return parsed != null && parsed > 0;
  }
}

// =============================================================================
// STRING HELPERS
// =============================================================================

class StringHelpers {
  StringHelpers._();

  // ── Capitalise first letter ────────────────────────────────────────────────
  static String capitalise(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  // ── Title case: "hello world" → "Hello World" ─────────────────────────────
  static String titleCase(String s) =>
      s.split(' ').map(capitalise).join(' ');

  // ── Initials: "Priya Rajan" → "PR" ───────────────────────────────────────
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // ── Truncate with ellipsis ────────────────────────────────────────────────
  static String truncate(String s, int maxLen) =>
      s.length <= maxLen ? s : '${s.substring(0, maxLen)}…';

  // ── Mask phone: "9876543210" → "98•••••210" ────────────────────────────────
  static String maskPhone(String phone) {
    if (phone.length < 6) return phone;
    return '${phone.substring(0, 2)}•••••${phone.substring(phone.length - 3)}';
  }

  // ── Mask email: "priya@gmail.com" → "pr••a@gmail.com" ────────────────────
  static String maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final local = parts[0];
    if (local.length <= 2) return email;
    final masked =
        '${local[0]}${local[1]}${'•' * (local.length - 3)}${local[local.length - 1]}';
    return '$masked@${parts[1]}';
  }

  // ── Order number display: "#BN-000123" ────────────────────────────────────
  static String formatOrderNumber(String raw) =>
      raw.startsWith('#') ? raw : '#$raw';

  // ── Pluralise: item(s) ────────────────────────────────────────────────────
  static String pluralise(int count, String singular, [String? plural]) =>
      count == 1 ? '$count $singular' : '$count ${plural ?? '${singular}s'}';

  // ── Remove all whitespace ─────────────────────────────────────────────────
  static String compact(String s) => s.replaceAll(RegExp(r'\s+'), '');

  // ── Is blank (null or whitespace only) ────────────────────────────────────
  static bool isBlank(String? s) => s == null || s.trim().isEmpty;
}

// =============================================================================
// ORDER HELPERS
// =============================================================================

class OrderHelpers {
  OrderHelpers._();

  // ── Generate a readable order number ──────────────────────────────────────
  static String generateOrderNumber() {
    final ts = DateTime.now().millisecondsSinceEpoch.toString();
    return 'BN-${ts.substring(ts.length - 6)}';
  }

  // ── Estimated delivery label ───────────────────────────────────────────────
  static String estimatedDelivery(DateTime requestedDate, String timeSlot) {
    final rel = DateHelpers.formatRelativeDate(requestedDate);
    return '$rel · $timeSlot';
  }

  // ── Progress percent for order tracking (0.0 → 1.0) ──────────────────────
  static double trackingProgress(String status) {
    const map = {
      'pending'         : 0.0,
      'confirmed'       : 0.2,
      'inProgress'      : 0.5,
      'readyForPickup'  : 0.75,
      'outForDelivery'  : 0.88,
      'delivered'       : 1.0,
    };
    return map[status] ?? 0.0;
  }

  // ── Human-readable payment method ─────────────────────────────────────────
  static String paymentLabel(String method) {
    switch (method.toLowerCase()) {
      case 'cod':  return 'Cash on Delivery';
      case 'upi':  return 'UPI Payment';
      case 'card': return 'Card Payment';
      default:     return method;
    }
  }

  // ── Payment icon ──────────────────────────────────────────────────────────
  static String paymentIcon(String method) {
    switch (method.toLowerCase()) {
      case 'cod':  return '💵';
      case 'upi':  return '📱';
      case 'card': return '💳';
      default:     return '💰';
    }
  }
}

// =============================================================================
// DEVICE / UI HELPERS
// =============================================================================

class UIHelpers {
  UIHelpers._();

  // ── Dismiss keyboard ──────────────────────────────────────────────────────
  static void dismissKeyboard(BuildContext context) =>
      FocusScope.of(context).unfocus();

  // ── Bottom sheet padding (accounts for keyboard) ──────────────────────────
  static double bottomSheetPadding(BuildContext context) =>
      MediaQuery.of(context).viewInsets.bottom + 24;

  // ── Safe bottom padding ───────────────────────────────────────────────────
  static double safeBottom(BuildContext context) =>
      MediaQuery.of(context).padding.bottom;

  // ── Screen width / height ────────────────────────────────────────────────
  static double screenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static double screenHeight(BuildContext context) =>
      MediaQuery.of(context).size.height;

  // ── Is small screen (< 360px) ────────────────────────────────────────────
  static bool isSmallScreen(BuildContext context) =>
      screenWidth(context) < 360;

  // ── Standard snack bar ───────────────────────────────────────────────────
  static void showSnack(
      BuildContext context,
      String message, {
        bool isError = false,
        bool isSuccess = false,
        Duration duration = AppConstants.snackBarDuration,
      }) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    // Determine color
    const caramel   = Color(0xFFBF8A4E);
    const pistachio = Color(0xFF7A9E7E);
    const error     = Color(0xFFC04040);

    final bg = isError
        ? error
        : isSuccess
        ? pistachio
        : caramel;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        backgroundColor: bg,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Confirm dialog ────────────────────────────────────────────────────────
  static Future<bool> confirm(
      BuildContext context, {
        required String title,
        required String message,
        String confirmLabel = 'Confirm',
        String cancelLabel = 'Cancel',
        bool isDangerous = false,
      }) async {
    const inkLight  = Color(0xFF2C1F14);
    const mutedLight = Color(0xFF9C8878);
    const caramel   = Color(0xFFBF8A4E);
    const error     = Color(0xFFC04040);
    const surface   = Color(0xFFFFFFFF);
    const border    = Color(0xFFEEE4D8);

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 0.8),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: inkLight,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 13, color: mutedLight, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel,
                style: const TextStyle(color: mutedLight, fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              confirmLabel,
              style: TextStyle(
                color: isDangerous ? error : caramel,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}