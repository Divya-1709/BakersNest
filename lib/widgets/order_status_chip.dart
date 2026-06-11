// =============================================================================
// ORDER STATUS CHIP — Reusable
// Place at: lib/widgets/order_status_chip.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../models/order_model.dart';

enum ChipSize { small, medium, large }

class OrderStatusChip extends StatelessWidget {
  final OrderStatus status;
  final ChipSize size;

  /// If true, adds a subtle pulsing dot for active/in-progress statuses.
  final bool animated;

  const OrderStatusChip({
    super.key,
    required this.status,
    this.size = ChipSize.medium,
    this.animated = false,
  });

  // ── Color mapping ──────────────────────────────────────────────────────────
  Color get _fgColor {
    switch (status) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.confirmed:
        return AppColors.caramel;
      case OrderStatus.inProgress:
        return AppColors.rose;
      case OrderStatus.readyForPickup:
        return AppColors.caramel;
      case OrderStatus.outForDelivery:
        return AppColors.caramelDark;
      case OrderStatus.delivered:
        return AppColors.pistachio;
      case OrderStatus.cancelled:
        return AppColors.error;
      case OrderStatus.refundInitiated:
        return AppColors.error;
      case OrderStatus.refunded:
        return AppColors.mutedLight;
    }
  }

  Color get _bgColor {
    switch (status) {
      case OrderStatus.pending:
        return AppColors.warningBg;
      case OrderStatus.confirmed:
        return AppColors.caramelLight.withValues(alpha: 0.25);
      case OrderStatus.inProgress:
        return AppColors.roseLight;
      case OrderStatus.readyForPickup:
        return AppColors.caramelLight.withValues(alpha: 0.25);
      case OrderStatus.outForDelivery:
        return AppColors.caramelLight.withValues(alpha: 0.18);
      case OrderStatus.delivered:
        return AppColors.pistachioLight;
      case OrderStatus.cancelled:
        return AppColors.errorBg;
      case OrderStatus.refundInitiated:
        return AppColors.errorBg;
      case OrderStatus.refunded:
        return AppColors.surfaceAltLight;
    }
  }

  String get _label {
    switch (status) {
      case OrderStatus.pending:        return 'Pending';
      case OrderStatus.confirmed:      return 'Confirmed';
      case OrderStatus.inProgress:     return 'Preparing';
      case OrderStatus.readyForPickup: return 'Ready';
      case OrderStatus.outForDelivery: return 'Out for Delivery';
      case OrderStatus.delivered:      return 'Delivered';
      case OrderStatus.cancelled:      return 'Cancelled';
      case OrderStatus.refundInitiated:return 'Refund Initiated';
      case OrderStatus.refunded:       return 'Refunded';
    }
  }

  IconData get _icon {
    switch (status) {
      case OrderStatus.pending:        return Icons.hourglass_top_rounded;
      case OrderStatus.confirmed:      return Icons.check_circle_outline_rounded;
      case OrderStatus.inProgress:     return Icons.bakery_dining_outlined;
      case OrderStatus.readyForPickup: return Icons.storefront_outlined;
      case OrderStatus.outForDelivery: return Icons.two_wheeler_rounded;
      case OrderStatus.delivered:      return Icons.check_circle_rounded;
      case OrderStatus.cancelled:      return Icons.cancel_outlined;
      case OrderStatus.refundInitiated:return Icons.currency_rupee_rounded;
      case OrderStatus.refunded:       return Icons.currency_rupee_rounded;
    }
  }

  bool get _isActive =>
      status == OrderStatus.pending ||
          status == OrderStatus.inProgress ||
          status == OrderStatus.outForDelivery;

  // ── Size config ────────────────────────────────────────────────────────────
  EdgeInsets get _padding {
    switch (size) {
      case ChipSize.small:  return const EdgeInsets.symmetric(horizontal: 8, vertical: 3);
      case ChipSize.medium: return const EdgeInsets.symmetric(horizontal: 10, vertical: 5);
      case ChipSize.large:  return const EdgeInsets.symmetric(horizontal: 14, vertical: 8);
    }
  }

  double get _fontSize {
    switch (size) {
      case ChipSize.small:  return 10;
      case ChipSize.medium: return 11;
      case ChipSize.large:  return 13;
    }
  }

  double get _dotSize {
    switch (size) {
      case ChipSize.small:  return 5;
      case ChipSize.medium: return 6;
      case ChipSize.large:  return 7;
    }
  }

  double get _iconSize {
    switch (size) {
      case ChipSize.small:  return 10;
      case ChipSize.medium: return 12;
      case ChipSize.large:  return 15;
    }
  }

  double get _borderRadius {
    switch (size) {
      case ChipSize.small:  return 6;
      case ChipSize.medium: return 8;
      case ChipSize.large:  return 10;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(_borderRadius),
        border: Border.all(
          color: _fgColor.withValues(alpha: 0.3),
          width: 0.6,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Dot or icon
          if (animated && _isActive)
            _PulsingDot(color: _fgColor, size: _dotSize)
          else
            Icon(_icon, size: _iconSize, color: _fgColor),
          SizedBox(width: size == ChipSize.small ? 4 : 5),
          Text(
            _label,
            style: GoogleFonts.jost(
              fontSize: _fontSize,
              fontWeight: FontWeight.w600,
              color: _fgColor,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// PULSING DOT — animated indicator for active statuses
// =============================================================================

class _PulsingDot extends StatefulWidget {
  final Color color;
  final double size;
  const _PulsingDot({required this.color, required this.size});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 0.7, end: 1.3).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _opacity = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Transform.scale(
        scale: _scale.value,
        child: Opacity(
          opacity: _opacity.value,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// ORDER STATUS STEPPER — horizontal timeline (used in tracking / order detail)
// =============================================================================

class OrderStatusStepper extends StatelessWidget {
  final OrderStatus currentStatus;

  const OrderStatusStepper({super.key, required this.currentStatus});

  static const _steps = [
    (OrderStatus.pending,        'Placed',    Icons.receipt_outlined),
    (OrderStatus.confirmed,      'Confirmed', Icons.check_rounded),
    (OrderStatus.inProgress,     'Baking',    Icons.bakery_dining_outlined),
    (OrderStatus.outForDelivery, 'On the way',Icons.two_wheeler_rounded),
    (OrderStatus.delivered,      'Delivered', Icons.home_rounded),
  ];

  int get _activeIndex {
    switch (currentStatus) {
      case OrderStatus.pending:        return 0;
      case OrderStatus.confirmed:      return 1;
      case OrderStatus.inProgress:
      case OrderStatus.readyForPickup: return 2;
      case OrderStatus.outForDelivery: return 3;
      case OrderStatus.delivered:      return 4;
      default:                         return -1; // cancelled/refund
    }
  }

  bool get _isCancelled =>
      currentStatus == OrderStatus.cancelled ||
          currentStatus == OrderStatus.refundInitiated ||
          currentStatus == OrderStatus.refunded;

  @override
  Widget build(BuildContext context) {
    if (_isCancelled) return _buildCancelledBanner();

    final active = _activeIndex;

    return Row(
      children: List.generate(_steps.length * 2 - 1, (i) {
        // Even indices = step nodes, odd = connector lines
        if (i.isOdd) {
          final stepIndex = i ~/ 2;
          final done = stepIndex < active;
          return Expanded(
            child: Container(
              height: 2,
              color: done
                  ? AppColors.caramel
                  : AppColors.borderLight,
            ),
          );
        }

        final stepIndex = i ~/ 2;
        final step = _steps[stepIndex];
        final isDone    = stepIndex < active;
        final isActive  = stepIndex == active;
        final isPending = stepIndex > active;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Circle
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isActive ? 34 : 28,
              height: isActive ? 34 : 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone
                    ? AppColors.caramel
                    : isActive
                    ? AppColors.inkLight
                    : AppColors.surfaceAltLight,
                border: Border.all(
                  color: isPending ? AppColors.borderLight : Colors.transparent,
                  width: 1.5,
                ),
                boxShadow: isActive
                    ? [
                  BoxShadow(
                    color: AppColors.caramel.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ]
                    : null,
              ),
              child: Icon(
                isDone ? Icons.check_rounded : step.$3,
                size: isActive ? 16 : 13,
                color: isDone || isActive ? Colors.white : AppColors.hintLight,
              ),
            ),
            const SizedBox(height: 6),
            // Label
            Text(
              step.$2,
              style: GoogleFonts.jost(
                fontSize: 9,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                color: isActive
                    ? AppColors.inkLight
                    : isDone
                    ? AppColors.caramel
                    : AppColors.hintLight,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        );
      }),
    );
  }

  Widget _buildCancelledBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppColors.error.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Row(
        children: [
          const Icon(Icons.cancel_outlined,
              size: 18, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              currentStatus == OrderStatus.refunded
                  ? 'Order cancelled · Refund processed'
                  : currentStatus == OrderStatus.refundInitiated
                  ? 'Order cancelled · Refund in progress'
                  : 'This order has been cancelled',
              style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}