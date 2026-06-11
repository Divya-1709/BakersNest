// =============================================================================
// BAKER ORDERS SCREEN
// Tabbed view: All / Pending / In Progress / Ready / Delivered / Cancelled
// Baker can update status, add notes, view full order details
// Place at: lib/screens/baker/orders_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order_model.dart';
import '../../models/cart_item_model.dart';
import '../../providers/order_provider.dart';

class BakerOrdersScreen extends StatefulWidget {
  const BakerOrdersScreen({super.key});
  @override
  State<BakerOrdersScreen> createState() => _BakerOrdersScreenState();
}

class _BakerOrdersScreenState extends State<BakerOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  final _tabs = [
    ('All', null),
    ('Pending', OrderStatus.pending),
    ('In Progress', OrderStatus.inProgress),
    ('Ready', OrderStatus.readyForPickup),
    ('Delivered', OrderStatus.delivered),
    ('Cancelled', OrderStatus.cancelled),
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().initBakerOrders();
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: _tabs
                    .map((t) => _OrderTab(filterStatus: t.$2))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20,
        right: 20,
        bottom: 12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgLight, // Fixed: moved color inside decoration
        border: Border(
            bottom: BorderSide(color: AppColors.borderLight, width: 0.8)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight, width: 0.8),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 15, color: AppColors.inkLight),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Orders',
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight)),
                Consumer<OrderProvider>(
                  builder: (_, p, __) => Text(
                    '${p.bakerOrders.length} total orders',
                    style: GoogleFonts.jost(
                        fontSize: 12, color: AppColors.mutedLight),
                  ),
                ),
              ],
            ),
          ),
          // Pending badge
          Consumer<OrderProvider>(
            builder: (_, p, __) => p.pendingCount > 0
                ? Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.warningBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                    width: 0.8),
              ),
              child: Text(
                '${p.pendingCount} new',
                style: GoogleFonts.jost(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning),
              ),
            )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }

  // ── Tab Bar ────────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      color: AppColors.bgLight,
      child: TabBar(
        controller: _tabCtrl,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelStyle: GoogleFonts.jost(
            fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
        GoogleFonts.jost(fontSize: 13, fontWeight: FontWeight.w400),
        labelColor: AppColors.caramel,
        unselectedLabelColor: AppColors.mutedLight,
        indicatorColor: AppColors.caramel,
        indicatorWeight: 2,
        dividerColor: AppColors.borderLight,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        tabs: _tabs
            .map((t) => Tab(text: t.$1))
            .toList(),
      ),
    );
  }
}

// =============================================================================
// ORDER TAB — one tab per status filter
// =============================================================================

class _OrderTab extends StatelessWidget {
  final OrderStatus? filterStatus;
  const _OrderTab({this.filterStatus});

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderProvider>(
      builder: (context, provider, _) {
        final orders = filterStatus == null
            ? provider.bakerOrders
            : provider.getOrdersByStatus(filterStatus!);

        if (orders.isEmpty) {
          return _EmptyOrders(status: filterStatus);
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
          itemCount: orders.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _OrderCard(
            order: orders[i],
            onTap: () => _openDetail(context, orders[i]),
          ),
        );
      },
    );
  }

  void _openDetail(BuildContext context, OrderModel order) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
    );
  }
}

// =============================================================================
// ORDER CARD
// =============================================================================

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(order.status);
    final isPending = order.status == OrderStatus.pending;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPending
                ? AppColors.warning.withValues(alpha: 0.5)
                : AppColors.borderLight,
            width: isPending ? 1.2 : 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.orderNumber,
                          style: GoogleFonts.jost(
                              fontSize: 11,
                              color: AppColors.mutedLight,
                              letterSpacing: 0.3)),
                      const SizedBox(height: 2),
                      Text(order.customerName,
                          style: GoogleFonts.jost(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkLight)),
                    ],
                  ),
                ),
                _StatusChip(status: order.status, color: statusColor),
              ],
            ),
            const SizedBox(height: 10),
            Container(
                height: 0.5, color: AppColors.borderLight),
            const SizedBox(height: 10),

            // Items summary
            Text(
              _itemsSummary(order.items),
              style: GoogleFonts.jost(
                  fontSize: 12, color: AppColors.ink2Light),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Bottom row
            Row(
              children: [
                // Delivery type
                _InfoChip(
                  icon: order.deliveryType == DeliveryType.homeDelivery
                      ? Icons.delivery_dining_outlined
                      : Icons.storefront_outlined,
                  label: order.deliveryType == DeliveryType.homeDelivery
                      ? 'Delivery'
                      : 'Pickup',
                ),
                const SizedBox(width: 8),
                // Payment
                _InfoChip(
                  icon: Icons.payment_outlined,
                  label: _paymentLabel(order.paymentMethod),
                ),
                const Spacer(),
                Text(
                  '₹${order.totalAmount.toInt()}',
                  style: GoogleFonts.jost(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.caramel),
                ),
              ],
            ),

            // Pending action hint
            if (isPending) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text('Tap to confirm or reject',
                      style: GoogleFonts.jost(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.warning)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _itemsSummary(List<CartItemModel> items) {
    return items.map((i) => '${i.quantity}x ${i.productName}').join(', ');
  }

  String _paymentLabel(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.cashOnDelivery:
        return 'COD';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.card:
        return 'Card';
      default:
        return 'Online';
    }
  }

  Color _statusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.confirmed:
        return AppColors.caramel;
      case OrderStatus.inProgress:
        return const Color(0xFF7B6CF6);
      case OrderStatus.readyForPickup:
        return AppColors.pistachio;
      case OrderStatus.outForDelivery:
        return AppColors.pistachio;
      case OrderStatus.delivered:
        return AppColors.success;
      default:
        return AppColors.mutedLight;
    }
  }
}

// =============================================================================
// ORDER DETAIL SCREEN
// =============================================================================

class OrderDetailScreen extends StatefulWidget {
  final OrderModel order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late OrderModel _order;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
  }

  // ── Next status options ────────────────────────────────────────────────────
  List<(OrderStatus, String)> get _nextActions {
    switch (_order.status) {
      case OrderStatus.pending:
        return [
          (OrderStatus.confirmed, 'Confirm Order'),
          (OrderStatus.cancelled, 'Reject Order'),
        ];
      case OrderStatus.confirmed:
        return [(OrderStatus.inProgress, 'Start Preparing')];
      case OrderStatus.inProgress:
        return [(OrderStatus.readyForPickup, 'Mark Ready')];
      case OrderStatus.readyForPickup:
        if (_order.deliveryType == DeliveryType.homeDelivery) {
          return [(OrderStatus.outForDelivery, 'Out for Delivery')];
        }
        return [(OrderStatus.delivered, 'Mark Delivered')];
      case OrderStatus.outForDelivery:
        return [(OrderStatus.delivered, 'Mark Delivered')];
      default:
        return [];
    }
  }

  Future<void> _updateStatus(OrderStatus status) async {
    // Show note dialog for confirm/reject
    String? note;
    if (status == OrderStatus.confirmed ||
        status == OrderStatus.cancelled) {
      note = await _showNoteDialog(
        title: status == OrderStatus.confirmed
            ? 'Confirm Order'
            : 'Reject Order',
        hint: status == OrderStatus.confirmed
            ? 'Add a message for the customer (optional)'
            : 'Reason for rejection',
        isRequired: status == OrderStatus.cancelled,
      );
      if (status == OrderStatus.cancelled && (note == null || note.isEmpty)) {
        return; // Required for cancel
      }
    }

    setState(() => _isUpdating = true);
    final provider = context.read<OrderProvider>();
    final success = await provider.updateOrderStatus(
      orderId: _order.id,
      newStatus: status,
      note: note,
    );
    
    if (!mounted) return;
    setState(() => _isUpdating = false);

    if (success) {
      _showSnack(status == OrderStatus.cancelled
          ? 'Order rejected'
          : 'Status updated');
      // Refresh order in state
      final updated = provider.bakerOrders
          .where((o) => o.id == _order.id)
          .firstOrNull;
      if (updated != null) {
        setState(() => _order = updated);
      }
    } else {
      _showSnack('Failed to update status', isError: true);
    }
  }

  Future<String?> _showNoteDialog({
    required String title,
    required String hint,
    bool isRequired = false,
  }) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surfaceLight,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                maxLines: 3,
                autofocus: true,
                style: GoogleFonts.jost(
                    fontSize: 14, color: AppColors.inkLight),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.jost(
                      fontSize: 13, color: AppColors.hintLight),
                  filled: true,
                  fillColor: AppColors.bgLight,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: AppColors.borderLight, width: 0.8),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: AppColors.borderLight, width: 0.8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: AppColors.caramel, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, null),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: AppColors.borderLight, width: 0.8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding:
                        const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text('Cancel',
                          style: GoogleFonts.jost(
                              fontSize: 13,
                              color: AppColors.inkLight)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(ctx, ctrl.text.trim()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.caramel,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                        padding:
                        const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text('Confirm',
                          style: GoogleFonts.jost(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.caramel,
      behavior: SnackBarBehavior.floating,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding:
                const EdgeInsets.fromLTRB(20, 16, 20, 120),
                children: [
                  _buildStatusTimeline(),
                  const SizedBox(height: 16),
                  _buildCustomerCard(),
                  const SizedBox(height: 16),
                  _buildItemsCard(),
                  const SizedBox(height: 16),
                  _buildPricingCard(),
                  if (_order.deliveryAddress != null) ...[
                    const SizedBox(height: 16),
                    _buildDeliveryCard(),
                  ],
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _nextActions.isNotEmpty
            ? _buildActionBar()
            : null,
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    final statusColor = _orderStatusColor(_order.status);
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20,
        right: 20,
        bottom: 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgLight, // Fixed: moved color inside decoration
        border: Border(
            bottom:
            BorderSide(color: AppColors.borderLight, width: 0.8)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.borderLight, width: 0.8),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 15, color: AppColors.inkLight),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_order.orderNumber,
                    style: GoogleFonts.jost(
                        fontSize: 11,
                        color: AppColors.mutedLight,
                        letterSpacing: 0.3)),
                Text(_order.customerName,
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight)),
              ],
            ),
          ),
          _StatusChip(status: _order.status, color: statusColor),
        ],
      ),
    );
  }

  // ── Status Timeline ────────────────────────────────────────────────────────
  Widget _buildStatusTimeline() {
    return _DetailCard(
      title: 'Order Timeline',
      child: Column(
        children: _order.statusHistory.reversed
            .toList()
            .asMap()
            .entries
            .map((e) {
          final event = e.value;
          final isFirst = e.key == 0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFirst
                          ? _orderStatusColor(event.status)
                          : AppColors.borderLight,
                    ),
                  ),
                  if (e.key <
                      _order.statusHistory.length - 1)
                    Container(
                        width: 1.5,
                        height: 32,
                        color: AppColors.borderLight),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_statusLabel(event.status),
                          style: GoogleFonts.jost(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isFirst
                                  ? AppColors.inkLight
                                  : AppColors.mutedLight)),
                      if (event.note != null &&
                          event.note!.isNotEmpty)
                        Text(event.note!,
                            style: GoogleFonts.jost(
                                fontSize: 11,
                                color: AppColors.mutedLight)),
                      Text(
                        _formatTime(event.timestamp),
                        style: GoogleFonts.jost(
                            fontSize: 10,
                            color: AppColors.hintLight),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Customer Card ──────────────────────────────────────────────────────────
  Widget _buildCustomerCard() {
    return _DetailCard(
      title: 'Customer',
      child: Column(
        children: [
          _InfoRow('Name', _order.customerName),
          _InfoRow('Phone', _order.customerPhone),
          _InfoRow('Email', _order.customerEmail),
          _InfoRow('Payment',
              _paymentLabel(_order.paymentMethod),
              isLast: true),
        ],
      ),
    );
  }

  // ── Items Card ─────────────────────────────────────────────────────────────
  Widget _buildItemsCard() {
    return _DetailCard(
      title: 'Items (${_order.items.length})',
      child: Column(
        children: _order.items.asMap().entries.map((e) {
          final item = e.value;
          final isLast = e.key == _order.items.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text('${item.quantity}x',
                            style: GoogleFonts.jost(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.caramel)),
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
                          if (item.variantLabel != null)
                            Text(item.variantLabel!,
                                style: GoogleFonts.jost(
                                    fontSize: 11,
                                    color: AppColors.mutedLight)),
                          if (item.customMessage != null &&
                              item.customMessage!.isNotEmpty)
                            Text('Message: "${item.customMessage}"',
                                style: GoogleFonts.jost(
                                    fontSize: 11,
                                    color: AppColors.rose,
                                    fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                    Text('₹${item.lineTotal.toInt()}',
                        style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkLight)),
                  ],
                ),
              ),
              if (!isLast)
                Container(
                    height: 0.5, color: AppColors.borderLight),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Pricing Card ───────────────────────────────────────────────────────────
  Widget _buildPricingCard() {
    return _DetailCard(
      title: 'Pricing',
      child: Column(
        children: [
          _PriceRow('Subtotal', _order.subtotal),
          if (_order.deliveryCharge > 0)
            _PriceRow('Delivery', _order.deliveryCharge),
          if (_order.discountAmount > 0)
            _PriceRow('Discount', -_order.discountAmount,
                isDiscount: true),
          Container(
              height: 0.5,
              color: AppColors.borderLight,
              margin: const EdgeInsets.symmetric(vertical: 8)),
          Row(
            children: [
              Text('Total',
                  style: GoogleFonts.jost(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
              const Spacer(),
              Text('₹${_order.totalAmount.toInt()}',
                  style: GoogleFonts.jost(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.caramel)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Delivery Card ──────────────────────────────────────────────────────────
  Widget _buildDeliveryCard() {
    final addr = _order.deliveryAddress;
    if (addr == null) return const SizedBox();
    return _DetailCard(
      title: 'Delivery Address',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(addr.fullName,
              style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkLight)),
          const SizedBox(height: 4),
          Text(addr.formatted,
              style: GoogleFonts.jost(
                  fontSize: 12,
                  color: AppColors.mutedLight,
                  height: 1.5)),
          if (_order.deliveryTimeSlot != null) ...[
            const SizedBox(height: 6),
            Text('Slot: ${_order.deliveryTimeSlot}',
                style: GoogleFonts.jost(
                    fontSize: 12, color: AppColors.caramel)),
          ],
        ],
      ),
    );
  }

  // ── Action Bar ─────────────────────────────────────────────────────────────
  Widget _buildActionBar() {
    final actions = _nextActions;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, MediaQuery.of(context).padding.bottom + 14),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        border: Border(
            top: BorderSide(color: AppColors.borderLight, width: 0.8)),
      ),
      child: Row(
        children: actions.asMap().entries.map((e) {
          final i = e.key;
          final action = e.value;
          final isReject = action.$1 == OrderStatus.cancelled;
          return Expanded(
            child: Padding(
              padding:
              EdgeInsets.only(left: i > 0 ? 10 : 0),
              child: SizedBox(
                height: 50,
                child: isReject
                    ? OutlinedButton(
                  onPressed: _isUpdating
                      ? null
                      : () => _updateStatus(action.$1),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                        color: AppColors.error, width: 1),
                    shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14)),
                  ),
                  child: Text(action.$2,
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error)),
                )
                    : ElevatedButton(
                  onPressed: _isUpdating
                      ? null
                      : () => _updateStatus(action.$1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.caramel,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _isUpdating
                      ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white))
                      : Text(action.$2,
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  String _formatTime(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year}  $h:$min $ampm';
  }

  String _statusLabel(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'Order Placed';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.inProgress:
        return 'Being Prepared';
      case OrderStatus.readyForPickup:
        return 'Ready';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
      default:
        return s.name;
    }
  }

  String _paymentLabel(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.cashOnDelivery:
        return 'Cash on Delivery';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.card:
        return 'Card';
      default:
        return 'Online';
    }
  }

  Color _orderStatusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.confirmed:
        return AppColors.caramel;
      case OrderStatus.inProgress:
        return const Color(0xFF7B6CF6);
      case OrderStatus.readyForPickup:
        return AppColors.pistachio;
      case OrderStatus.outForDelivery:
        return AppColors.pistachio;
      case OrderStatus.delivered:
        return AppColors.success;
      default:
        return AppColors.mutedLight;
    }
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _StatusChip extends StatelessWidget {
  final OrderStatus status;
  final Color color;
  const _StatusChip({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border:
        Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Text(
        _label(status),
        style: GoogleFonts.jost(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color),
      ),
    );
  }

  String _label(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.inProgress:
        return 'Preparing';
      case OrderStatus.readyForPickup:
        return 'Ready';
      case OrderStatus.outForDelivery:
        return 'On the way';
      case OrderStatus.delivered:
        return 'Delivered';
      default:
        return 'Cancelled';
    }
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.mutedLight),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 11, color: AppColors.mutedLight)),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _DetailCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final bool isLast;
  const _InfoRow(this.label, this.value, {this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        children: [
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 12, color: AppColors.mutedLight)),
          const Spacer(),
          Text(value,
              style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkLight)),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isDiscount;
  const _PriceRow(this.label, this.amount, {this.isDiscount = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight)),
          const Spacer(),
          Text(
            isDiscount
                ? '-₹${amount.abs().toInt()}'
                : '₹${amount.toInt()}',
            style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isDiscount
                    ? AppColors.success
                    : AppColors.inkLight),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  final OrderStatus? status;
  const _EmptyOrders({this.status});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Icon(Icons.receipt_long_outlined,
                  size: 28, color: AppColors.mutedLight),
            ),
            const SizedBox(height: 16),
            Text('No orders here',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 6),
            Text(
              status == null
                  ? 'New orders will show up here'
                  : 'No ${_statusLabel(status!).toLowerCase()} orders',
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.inProgress:
        return 'In Progress';
      case OrderStatus.readyForPickup:
        return 'Ready';
      case OrderStatus.delivered:
        return 'Delivered';
      default:
        return 'Cancelled';
    }
  }
}
