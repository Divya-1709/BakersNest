// =============================================================================
// ORDER TRACKING SCREEN
// Place at: lib/screens/customer/order_tracking_screen.dart
// =============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order_model.dart';
import '../../models/cart_item_model.dart';
import '../../services/order_service.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  OrderModel? _order;
  bool _isLoading = true;
  StreamSubscription? _sub;

  // Status pipeline steps shown in tracker
  final _steps = [
    (OrderStatus.pending, Icons.receipt_long_outlined, 'Order Placed'),
    (OrderStatus.confirmed, Icons.check_circle_outlined, 'Confirmed'),
    (OrderStatus.inProgress, Icons.outdoor_grill_outlined, 'Baking'),
    (OrderStatus.readyForPickup, Icons.inventory_2_outlined, 'Ready'),
    (OrderStatus.outForDelivery, Icons.delivery_dining_outlined, 'On the way'),
    (OrderStatus.delivered, Icons.celebration_outlined, 'Delivered'),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _loadOrder();
  }

  void _loadOrder() {
    _sub = OrderService()
        .getCustomerOrdersStream(
        '') // We'll use getOrderById via a stream workaround below
        .listen((_) {});
    _sub?.cancel();

    // Use one-time fetch + polling via stream on orders collection
    _fetchOrder();

    // Listen to order doc via getAllOrders stream filtered
    final orderService = OrderService();
    // Re-fetch every time customer orders stream updates
    _sub = orderService.getCustomerOrdersStream('').listen((_) {});
    _sub?.cancel();

    // Proper: listen to the specific order
    _listenToOrder();
  }

  void _listenToOrder() {
    // Listen via Firestore stream for this specific order
    final service = OrderService();
    // Use a timer-based refresh since getOrderById is Future, not Stream
    _fetchOrder();
    // Real-time: re-fetch on a 5s interval as an approximation
    // A full implementation would add a Stream<OrderModel?> getOrderStream(id)
    Timer.periodic(const Duration(seconds: 5), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      _fetchOrder();
    });
  }

  Future<void> _fetchOrder() async {
    final order = await OrderService().getOrderById(widget.orderId);
    if (mounted) {
      setState(() {
        _order = order;
        _isLoading = false;
      });
      if (!_animCtrl.isCompleted) _animCtrl.forward();
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _sub?.cancel();
    super.dispose();
  }

  int get _currentStepIndex {
    if (_order == null) return 0;
    final status = _order!.status;
    if (status == OrderStatus.cancelled ||
        status == OrderStatus.refundInitiated ||
        status == OrderStatus.refunded) return -1;
    for (int i = 0; i < _steps.length; i++) {
      if (_steps[i].$1 == status) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        appBar: _buildAppBar(),
        body: _isLoading
            ? const Center(
            child: CircularProgressIndicator(color: AppColors.caramel))
            : _order == null
            ? _buildNotFound()
            : FadeTransition(
          opacity: _fade,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              children: [
                _buildStatusHero(),
                if (_order!.status == OrderStatus.cancelled ||
                    _order!.status == OrderStatus.refundInitiated ||
                    _order!.status == OrderStatus.refunded)
                  _buildCancelledCard()
                else
                  _buildProgressTracker(),
                if (_order!.estimatedReadyTime != null)
                  _buildEstimatedTime(),
                if (_order!.bakerNote != null &&
                    _order!.bakerNote!.isNotEmpty)
                  _buildBakerNote(),
                _buildStatusTimeline(),
                _buildOrderItems(),
                _buildPriceSummary(),
                _buildDeliveryInfo(),
                if (_order!.isReviewable) _buildReviewPrompt(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceLight,
      elevation: 0,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 16, color: AppColors.inkLight),
      ),
      title: Column(
        children: [
          Text('Track Order',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          if (_order != null)
            Text(_order!.orderNumber,
                style: GoogleFonts.jost(
                    fontSize: 10, color: AppColors.mutedLight)),
        ],
      ),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.borderLight),
      ),
    );
  }

  // ── Status Hero ────────────────────────────────────────────────────────────
  Widget _buildStatusHero() {
    final order = _order!;
    final isCancelled = order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.refundInitiated ||
        order.status == OrderStatus.refunded;
    final isDelivered = order.status == OrderStatus.delivered;

    Color bgColor = isCancelled
        ? AppColors.errorBg
        : isDelivered
        ? AppColors.pistachioLight
        : AppColors.surfaceAltLight;
    Color iconColor = isCancelled
        ? AppColors.error
        : isDelivered
        ? AppColors.pistachioDark
        : AppColors.caramel;
    IconData icon = isCancelled
        ? Icons.cancel_outlined
        : isDelivered
        ? Icons.check_circle_outline_rounded
        : Icons.schedule_outlined;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: 14),
          Text(
            order.statusLabel,
            style: GoogleFonts.cormorantGaramond(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight),
          ),
          const SizedBox(height: 4),
          Text(
            _statusSubtitle(order),
            style: GoogleFonts.jost(
                fontSize: 12,
                color: AppColors.mutedLight,
                height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceAltLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderLight, width: 0.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 12, color: AppColors.mutedLight),
                const SizedBox(width: 6),
                Text(
                  'Delivery: ${_formatDate(order.requestedDeliveryDate)}',
                  style: GoogleFonts.jost(
                      fontSize: 12,
                      color: AppColors.ink2Light,
                      fontWeight: FontWeight.w500),
                ),
                if (order.deliveryTimeSlot != null) ...[
                  Text(' · ',
                      style: GoogleFonts.jost(
                          fontSize: 12, color: AppColors.mutedLight)),
                  Text(
                    order.deliveryTimeSlot!,
                    style: GoogleFonts.jost(
                        fontSize: 12, color: AppColors.ink2Light),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Progress Tracker ───────────────────────────────────────────────────────
  Widget _buildProgressTracker() {
    final currentIdx = _currentStepIndex;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: _steps.asMap().entries.map((e) {
          final i = e.key;
          final step = e.value;
          final isDone = i <= currentIdx;
          final isCurrent = i == currentIdx;
          final isLast = i == _steps.length - 1;

          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone
                              ? (isCurrent
                              ? AppColors.caramel
                              : AppColors.pistachio)
                              : AppColors.surfaceAltLight,
                          border: Border.all(
                            color: isDone
                                ? (isCurrent
                                ? AppColors.caramel
                                : AppColors.pistachio)
                                : AppColors.borderLight,
                            width: 1.5,
                          ),
                          boxShadow: isCurrent
                              ? [
                            BoxShadow(
                              color: AppColors.caramel
                                  .withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 2,
                            )
                          ]
                              : null,
                        ),
                        child: Icon(
                          step.$2,
                          size: 16,
                          color: isDone ? Colors.white : AppColors.hintLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        step.$3,
                        style: GoogleFonts.jost(
                          fontSize: 9,
                          fontWeight:
                          isCurrent ? FontWeight.w700 : FontWeight.w400,
                          color:
                          isDone ? AppColors.inkLight : AppColors.hintLight,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: i < currentIdx
                            ? AppColors.pistachio
                            : AppColors.borderLight,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Cancelled Card ─────────────────────────────────────────────────────────
  Widget _buildCancelledCard() {
    final order = _order!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.error.withValues(alpha: 0.2), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  size: 16, color: AppColors.error),
              const SizedBox(width: 8),
              Text('Order Cancelled',
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error)),
            ],
          ),
          if (order.cancellationReason != null) ...[
            const SizedBox(height: 6),
            Text(
              order.cancellationReason!,
              style: GoogleFonts.jost(
                  fontSize: 12,
                  color: AppColors.error.withValues(alpha: 0.8)),
            ),
          ],
          if (order.status == OrderStatus.refundInitiated ||
              order.status == OrderStatus.refunded) ...[
            const SizedBox(height: 8),
            Text(
              order.status == OrderStatus.refunded
                  ? '✓ Refund of ₹${order.refundAmount?.toInt() ?? order.totalAmount.toInt()} processed'
                  : '⏳ Refund being processed...',
              style: GoogleFonts.jost(
                  fontSize: 12,
                  color: AppColors.pistachio,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ],
      ),
    );
  }

  // ── Estimated Time ─────────────────────────────────────────────────────────
  Widget _buildEstimatedTime() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.2), width: 0.8),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded,
              size: 16, color: AppColors.warning),
          const SizedBox(width: 10),
          Text(
            'Estimated: ${_order!.estimatedReadyTime}',
            style: GoogleFonts.jost(
                fontSize: 13,
                color: AppColors.warning,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  // ── Baker Note ─────────────────────────────────────────────────────────────
  Widget _buildBakerNote() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.bakery_dining_outlined,
              size: 16, color: AppColors.caramel),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Note from Baker',
                    style: GoogleFonts.jost(
                        fontSize: 11,
                        color: AppColors.mutedLight,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text(
                  _order!.bakerNote!,
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      color: AppColors.inkLight,
                      fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Status Timeline ────────────────────────────────────────────────────────
  Widget _buildStatusTimeline() {
    final history = _order!.statusHistory.reversed.toList();
    if (history.isEmpty) return const SizedBox.shrink();

    return _Card(
      title: 'Status History',
      child: Column(
        children: history.asMap().entries.map((e) {
          final i = e.key;
          final event = e.value;
          final isFirst = i == 0;
          final isLast = i == history.length - 1;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Timeline bar
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                          isFirst ? AppColors.caramel : AppColors.borderLight,
                          border: Border.all(
                              color: isFirst
                                  ? AppColors.caramel
                                  : AppColors.mutedLight,
                              width: 1.5),
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1,
                            color: AppColors.borderLight,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _statusLabel(event.status),
                          style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: isFirst
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isFirst
                                ? AppColors.inkLight
                                : AppColors.ink2Light,
                          ),
                        ),
                        if (event.note != null &&
                            event.note!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            event.note!,
                            style: GoogleFonts.jost(
                                fontSize: 11,
                                color: AppColors.mutedLight,
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          _formatDateTime(event.timestamp),
                          style: GoogleFonts.jost(
                              fontSize: 10, color: AppColors.hintLight),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Order Items ────────────────────────────────────────────────────────────
  Widget _buildOrderItems() {
    final items = _order!.items;
    return _Card(
      title: 'Items Ordered',
      child: Column(
        children: items.asMap().entries.map((e) {
          final i = e.key;
          final item = e.value;
          final isLast = i == items.length - 1;
          return Column(
            children: [
              _ItemRow(item: item),
              if (!isLast) ...[
                const SizedBox(height: 10),
                Container(height: 0.5, color: AppColors.borderLight),
                const SizedBox(height: 10),
              ],
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Price Summary ──────────────────────────────────────────────────────────
  Widget _buildPriceSummary() {
    final order = _order!;
    return _Card(
      title: 'Payment Summary',
      child: Column(
        children: [
          _Row('Subtotal', '₹${order.subtotal.toInt()}'),
          const SizedBox(height: 6),
          _Row(
            'Delivery',
            order.deliveryCharge == 0
                ? 'Free'
                : '₹${order.deliveryCharge.toInt()}',
            valueColor: order.deliveryCharge == 0
                ? AppColors.pistachio
                : null,
          ),
          if (order.discountAmount > 0) ...[
            const SizedBox(height: 6),
            _Row('Discount', '−₹${order.discountAmount.toInt()}',
                valueColor: AppColors.pistachio),
          ],
          const SizedBox(height: 10),
          Container(height: 0.5, color: AppColors.borderLight),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('Total Paid',
                  style: GoogleFonts.jost(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
              const Spacer(),
              Text('₹${order.totalAmount.toInt()}',
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.caramel)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Payment',
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight)),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAltLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _paymentLabel(order.paymentMethod),
                  style: GoogleFonts.jost(
                      fontSize: 11,
                      color: AppColors.ink2Light,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          if (order.loyaltyPointsEarned > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.pistachioLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded,
                      size: 14, color: AppColors.pistachioDark),
                  const SizedBox(width: 6),
                  Text(
                    '+${order.loyaltyPointsEarned} loyalty points earned',
                    style: GoogleFonts.jost(
                        fontSize: 12,
                        color: AppColors.pistachioDark,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Delivery Info ──────────────────────────────────────────────────────────
  Widget _buildDeliveryInfo() {
    final order = _order!;
    return _Card(
      title: 'Delivery Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoRow(
            icon: order.deliveryType == DeliveryType.homeDelivery
                ? Icons.local_shipping_outlined
                : Icons.storefront_outlined,
            label: order.deliveryType == DeliveryType.homeDelivery
                ? 'Home Delivery'
                : 'Self Pickup',
          ),
          if (order.deliveryAddress != null) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: order.deliveryAddress!.formatted,
            ),
          ],
          if (order.deliveryPersonName != null) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.delivery_dining_outlined,
              label:
              '${order.deliveryPersonName} · ${order.deliveryPersonPhone ?? ''}',
            ),
          ],
        ],
      ),
    );
  }

  // ── Review Prompt ──────────────────────────────────────────────────────────
  Widget _buildReviewPrompt() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.caramelLight.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColors.caramel.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Column(
        children: [
          const Icon(Icons.star_border_rounded,
              size: 28, color: AppColors.caramel),
          const SizedBox(height: 10),
          Text('How was your order?',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 4),
          Text('Share your experience with the baker',
              style: GoogleFonts.jost(
                  fontSize: 12, color: AppColors.mutedLight)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _showReviewSheet(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.caramel,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text('Rate Your Order',
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  void _showReviewSheet() {
    double _rating = 4;
    final ctrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Rate Your Order',
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    5,
                        (i) => GestureDetector(
                      onTap: () => setS(() => _rating = i + 1),
                      child: Padding(
                        padding:
                        const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          i < _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 36,
                          color: AppColors.caramel,
                        ),
                      ),
                    )),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: ctrl,
                maxLines: 3,
                style: GoogleFonts.jost(
                    fontSize: 13, color: AppColors.inkLight),
                decoration: InputDecoration(
                  hintText: 'Tell us about your experience...',
                  hintStyle: GoogleFonts.jost(
                      fontSize: 12, color: AppColors.hintLight),
                  filled: true,
                  fillColor: AppColors.bgLight,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppColors.borderLight, width: 0.8),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppColors.borderLight, width: 0.8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppColors.caramel, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final order = _order!;
                    final productId = order.items.isNotEmpty
                        ? order.items.first.productId
                        : '';
                    await OrderService().submitReview(
                      orderId: order.id,
                      productId: productId,
                      customerId: order.customerId,
                      customerName: order.customerName,
                      rating: _rating,
                      reviewText: ctrl.text.trim().isEmpty
                          ? null
                          : ctrl.text.trim(),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Thank you for your review!',
                            style: GoogleFonts.jost(
                                fontSize: 13, color: Colors.white)),
                        backgroundColor: AppColors.pistachio,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        margin: const EdgeInsets.all(16),
                      ));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.caramel,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Submit Review',
                      style: GoogleFonts.jost(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotFound() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off_rounded,
              size: 48, color: AppColors.hintLight),
          const SizedBox(height: 16),
          Text('Order not found',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  String _statusSubtitle(OrderModel order) {
    switch (order.status) {
      case OrderStatus.pending:
        return 'Waiting for baker to confirm your order';
      case OrderStatus.confirmed:
        return 'Baker has accepted your order';
      case OrderStatus.inProgress:
        return 'Your treats are being freshly baked';
      case OrderStatus.readyForPickup:
        return order.deliveryType == DeliveryType.selfPickup
            ? 'Your order is ready for pickup!'
            : 'Ready and waiting for pickup by delivery';
      case OrderStatus.outForDelivery:
        return 'Your order is on its way to you';
      case OrderStatus.delivered:
        return 'Enjoy your treats! 🧁';
      case OrderStatus.cancelled:
        return 'Your order has been cancelled';
      default:
        return '';
    }
  }

  String _statusLabel(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending: return 'Order Placed';
      case OrderStatus.confirmed: return 'Order Confirmed';
      case OrderStatus.inProgress: return 'Being Prepared';
      case OrderStatus.readyForPickup: return 'Ready';
      case OrderStatus.outForDelivery: return 'Out for Delivery';
      case OrderStatus.delivered: return 'Delivered';
      case OrderStatus.cancelled: return 'Cancelled';
      case OrderStatus.refundInitiated: return 'Refund Initiated';
      case OrderStatus.refunded: return 'Refunded';
    }
  }

  String _paymentLabel(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.cashOnDelivery: return 'Cash on Delivery';
      case PaymentMethod.upi: return 'UPI';
      case PaymentMethod.card: return 'Card';
      case PaymentMethod.netBanking: return 'Net Banking';
      case PaymentMethod.wallet: return 'Wallet';
    }
  }

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  String _formatDateTime(DateTime d) =>
      '${d.day} ${_months[d.month - 1]}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ];
}

// =============================================================================
// SHARED WIDGETS
// =============================================================================

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Row(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style:
            GoogleFonts.jost(fontSize: 13, color: AppColors.mutedLight)),
        const Spacer(),
        Text(value,
            style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: valueColor ?? AppColors.ink2Light)),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.mutedLight),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style:
              GoogleFonts.jost(fontSize: 13, color: AppColors.ink2Light)),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final CartItemModel item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.surfaceAltLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderLight, width: 0.5),
          ),
          child: Center(
            child: Text(
              '${item.quantity}×',
              style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.caramel),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.productName,
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkLight)),
              if (item.variantLabel != null ||
                  item.chosenFlavour != null)
                Text(
                  [
                    if (item.variantLabel != null)
                      item.variantLabel!,
                    if (item.chosenFlavour != null) item.chosenFlavour!,
                  ].join(' · '),
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight),
                ),
            ],
          ),
        ),
        Text('₹${item.lineTotal.toInt()}',
            style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink2Light)),
      ],
    );
  }
}