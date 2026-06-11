// =============================================================================
// ORDER HISTORY SCREEN
// Place at: lib/screens/customer/order_history_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import 'order_tracking_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  // Filter tabs
  final _tabs = ['All', 'Active', 'Delivered', 'Cancelled'];
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  List<OrderModel> _filterOrders(List<OrderModel> orders) {
    switch (_selectedTab) {
      case 1: // Active
        return orders.where((o) => o.isActive).toList();
      case 2: // Delivered
        return orders
            .where((o) => o.status == OrderStatus.delivered)
            .toList();
      case 3: // Cancelled
        return orders
            .where((o) =>
        o.status == OrderStatus.cancelled ||
            o.status == OrderStatus.refundInitiated ||
            o.status == OrderStatus.refunded)
            .toList();
      default:
        return orders;
    }
  }

  Future<void> _cancelOrder(
      BuildContext context, OrderModel order) async {
    final reason = await _showCancelSheet(context);
    if (reason == null) return;

    final result = await OrderService().cancelOrder(
      orderId: order.id,
      cancelledBy: 'customer',
      reason: reason,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        result.success ? 'Order cancelled.' : (result.errorMessage ?? 'Failed'),
        style: GoogleFonts.jost(fontSize: 13, color: Colors.white),
      ),
      backgroundColor:
      result.success ? AppColors.pistachio : AppColors.error,
      behavior: SnackBarBehavior.floating,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  Future<String?> _showCancelSheet(BuildContext context) async {
    final reasons = [
      'Changed my mind',
      'Ordered by mistake',
      'Delivery date not suitable',
      'Found a better option',
      'Other',
    ];
    String? selected;

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.borderLight,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              Text('Why are you cancelling?',
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
              const SizedBox(height: 16),
              ...reasons.map((r) => GestureDetector(
                onTap: () => setS(() => selected = r),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected == r
                          ? AppColors.errorBg
                          : AppColors.surfaceAltLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected == r
                            ? AppColors.error.withValues(alpha: 0.4)
                            : AppColors.borderLight,
                        width: selected == r ? 1.5 : 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(r,
                              style: GoogleFonts.jost(
                                  fontSize: 13,
                                  color: selected == r
                                      ? AppColors.error
                                      : AppColors.inkLight,
                                  fontWeight: selected == r
                                      ? FontWeight.w600
                                      : FontWeight.w400)),
                        ),
                        if (selected == r)
                          const Icon(Icons.check_rounded,
                              size: 16, color: AppColors.error),
                      ],
                    ),
                  ),
                ),
              )),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                  selected != null ? () => Navigator.pop(ctx, selected) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    disabledBackgroundColor: AppColors.borderLight,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Confirm Cancellation',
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

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        appBar: _buildAppBar(),
        body: user == null
            ? const Center(child: Text('Not logged in'))
            : FadeTransition(
          opacity: _fade,
          child: StreamBuilder<List<OrderModel>>(
            stream: OrderService()
                .getCustomerOrdersStream(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.caramel));
              }

              final allOrders = snapshot.data ?? [];
              final filtered = _filterOrders(allOrders);

              return Column(
                children: [
                  // Stats bar
                  if (allOrders.isNotEmpty)
                    _buildStatsBar(allOrders),

                  // Filter tabs
                  _buildFilterTabs(allOrders),

                  // Order list
                  Expanded(
                    child: filtered.isEmpty
                        ? _buildEmpty()
                        : ListView.builder(
                      physics:
                      const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(
                          top: 4, bottom: 24),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => _buildOrderCard(
                          context, filtered[i]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceLight,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Text('My Orders',
          style: GoogleFonts.cormorantGaramond(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.inkLight)),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.borderLight),
      ),
    );
  }

  // ── Stats Bar ──────────────────────────────────────────────────────────────
  Widget _buildStatsBar(List<OrderModel> orders) {
    final delivered =
        orders.where((o) => o.status == OrderStatus.delivered).length;
    final active = orders.where((o) => o.isActive).length;
    final totalSpent = orders
        .where((o) => o.status == OrderStatus.delivered)
        .fold(0.0, (s, o) => s + o.totalAmount);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: [
          _StatCell(
              value: '${orders.length}',
              label: 'Total',
              color: AppColors.caramel),
          _Divider(),
          _StatCell(
              value: '$active',
              label: 'Active',
              color: AppColors.warning),
          _Divider(),
          _StatCell(
              value: '$delivered',
              label: 'Delivered',
              color: AppColors.pistachio),
          _Divider(),
          _StatCell(
              value: '₹${totalSpent.toInt()}',
              label: 'Spent',
              color: AppColors.rose),
        ],
      ),
    );
  }

  // ── Filter Tabs ────────────────────────────────────────────────────────────
  Widget _buildFilterTabs(List<OrderModel> allOrders) {
    final counts = [
      allOrders.length,
      allOrders.where((o) => o.isActive).length,
      allOrders.where((o) => o.status == OrderStatus.delivered).length,
      allOrders
          .where((o) =>
      o.status == OrderStatus.cancelled ||
          o.status == OrderStatus.refunded)
          .length,
    ];

    return Container(
      height: 44,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final isSelected = _selectedTab == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.inkLight : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.inkLight
                      : AppColors.borderLight,
                  width: isSelected ? 1.5 : 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _tabs[i],
                    style: GoogleFonts.jost(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: isSelected ? Colors.white : AppColors.ink2Light,
                    ),
                  ),
                  if (counts[i] > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.2)
                            : AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${counts[i]}',
                        style: GoogleFonts.jost(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColors.mutedLight,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Order Card ─────────────────────────────────────────────────────────────
  Widget _buildOrderCard(BuildContext context, OrderModel order) {
    final statusColor = _statusColor(order.status);
    final statusBg = _statusBg(order.status);

    return GestureDetector(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  OrderTrackingScreen(orderId: order.id))),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  // Order number + date
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.orderNumber,
                          style: GoogleFonts.jost(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkLight,
                              letterSpacing: 0.3),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDateTime(order.createdAt),
                          style: GoogleFonts.jost(
                              fontSize: 11,
                              color: AppColors.mutedLight),
                        ),
                      ],
                    ),
                  ),
                  // Status chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                          width: 0.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle, color: statusColor),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          order.statusLabel,
                          style: GoogleFonts.jost(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Divider
            Container(height: 0.5, color: AppColors.borderLight),

            // Items preview
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Items list (max 2 shown)
                  ...order.items.take(2).map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAltLight,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                                color: AppColors.borderLight,
                                width: 0.5),
                          ),
                          child: Center(
                            child: Text('${item.quantity}×',
                                style: GoogleFonts.jost(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.caramel)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.productName,
                            style: GoogleFonts.jost(
                                fontSize: 12,
                                color: AppColors.ink2Light),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '₹${item.lineTotal.toInt()}',
                          style: GoogleFonts.jost(
                              fontSize: 12,
                              color: AppColors.mutedLight),
                        ),
                      ],
                    ),
                  )),
                  if (order.items.length > 2)
                    Text(
                      '+${order.items.length - 2} more item${order.items.length - 2 > 1 ? 's' : ''}',
                      style: GoogleFonts.jost(
                          fontSize: 11, color: AppColors.mutedLight),
                    ),

                  const SizedBox(height: 12),
                  Container(height: 0.5, color: AppColors.borderLight),
                  const SizedBox(height: 12),

                  // Total + delivery date + actions
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total',
                              style: GoogleFonts.jost(
                                  fontSize: 10,
                                  color: AppColors.mutedLight)),
                          Text(
                            '₹${order.totalAmount.toInt()}',
                            style: GoogleFonts.cormorantGaramond(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.caramel,
                                height: 1.0),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceAltLight,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                              color: AppColors.borderLight, width: 0.5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 10, color: AppColors.mutedLight),
                            const SizedBox(width: 4),
                            Text(
                              _formatDate(order.requestedDeliveryDate),
                              style: GoogleFonts.jost(
                                  fontSize: 10,
                                  color: AppColors.mutedLight),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Action buttons
                      if (order.isCancellable)
                        _ActionBtn(
                          label: 'Cancel',
                          color: AppColors.error,
                          bgColor: AppColors.errorBg,
                          onTap: () => _cancelOrder(context, order),
                        ),
                      const SizedBox(width: 8),
                      if (order.status == OrderStatus.delivered)
                        _ActionBtn(
                          label: 'Reorder',
                          color: AppColors.caramel,
                          bgColor: AppColors.caramelLight
                              .withValues(alpha: 0.25),
                          onTap: () => _showSnack(
                              'Reorder feature coming soon!'),
                        ),
                      _ActionBtn(
                        label: 'Track',
                        color: AppColors.inkLight,
                        bgColor: AppColors.surfaceAltLight,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => OrderTrackingScreen(
                                    orderId: order.id))),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty State ────────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    final labels = [
      ('No orders yet', 'Your order history will appear here'),
      ('No active orders', 'All your current orders will show up here'),
      ('No delivered orders', 'Completed orders will appear here'),
      ('No cancelled orders', 'Hope you never need this tab!'),
    ];
    final (title, subtitle) = labels[_selectedTab];

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.surfaceAltLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.receipt_long_outlined,
                size: 32, color: AppColors.caramel),
          ),
          const SizedBox(height: 18),
          Text(title,
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight)),
        ],
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: AppColors.caramel,
      behavior: SnackBarBehavior.floating,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Color _statusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending: return AppColors.warning;
      case OrderStatus.confirmed: return AppColors.caramel;
      case OrderStatus.inProgress: return AppColors.rose;
      case OrderStatus.readyForPickup: return AppColors.caramel;
      case OrderStatus.outForDelivery: return AppColors.caramel;
      case OrderStatus.delivered: return AppColors.pistachio;
      case OrderStatus.cancelled: return AppColors.error;
      case OrderStatus.refundInitiated: return AppColors.error;
      case OrderStatus.refunded: return AppColors.mutedLight;
    }
  }

  Color _statusBg(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending: return AppColors.warningBg;
      case OrderStatus.confirmed: return AppColors.caramelLight.withValues(alpha: 0.2);
      case OrderStatus.inProgress: return AppColors.roseLight;
      case OrderStatus.readyForPickup: return AppColors.caramelLight.withValues(alpha: 0.2);
      case OrderStatus.outForDelivery: return AppColors.caramelLight.withValues(alpha: 0.2);
      case OrderStatus.delivered: return AppColors.pistachioLight;
      case OrderStatus.cancelled: return AppColors.errorBg;
      case OrderStatus.refundInitiated: return AppColors.errorBg;
      case OrderStatus.refunded: return AppColors.surfaceAltLight;
    }
  }

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]}';

  String _formatDateTime(DateTime d) {
    final now = DateTime.now();
    if (d.day == now.day && d.month == now.month && d.year == now.year) {
      return 'Today, ${_time(d)}';
    }
    return '${d.day} ${_months[d.month - 1]} ${d.year}, ${_time(d)}';
  }

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ];
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCell(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                  height: 1.0)),
          const SizedBox(height: 3),
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 10, color: AppColors.mutedLight)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
        width: 0.5, height: 32, color: AppColors.borderLight);
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.label,
        required this.color,
        required this.bgColor,
        required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border:
          Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
        ),
        child: Text(label,
            style: GoogleFonts.jost(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color)),
      ),
    );
  }
}