// =============================================================================
// BAKER DASHBOARD SCREEN
// First screen after baker login — premium light theme
// Shows: earnings, pending/in-progress orders, quick actions, recent orders
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/order_service.dart';
import '../../models/order_model.dart';
import 'menu_screen.dart';
import 'add_edit_item_screen.dart';
import 'order_screen.dart';
import 'earnings_screen.dart';
import 'schedule_screen.dart';
import '../baker/baker_profile_screen.dart';

class BakerDashboardScreen extends StatefulWidget {
  const BakerDashboardScreen({super.key});
  @override
  State<BakerDashboardScreen> createState() => _BakerDashboardScreenState();
}

class _BakerDashboardScreenState extends State<BakerDashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  bool _shopOpen = true;

  final OrderService _orderService = OrderService();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    Future.delayed(
        const Duration(milliseconds: 100), () => _animCtrl.forward());
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = auth.user?.name ?? 'Baker';
    final firstName = name.split(' ').first;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(firstName),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 8),
                      _ShopToggleBar(
                        isOpen: _shopOpen,
                        onToggle: (v) => setState(() => _shopOpen = v),
                      ),
                      const SizedBox(height: 24),
                      _buildEarningsCard(),
                      const SizedBox(height: 20),
                      _buildOrderStatsRow(),
                      const SizedBox(height: 24),
                      _SectionLabel('Quick Actions'),
                      const SizedBox(height: 14),
                      _buildQuickActions(context),
                      const SizedBox(height: 24),
                      _SectionLabel('Recent Orders'),
                      const SizedBox(height: 14),
                      _buildRecentOrders(),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _BakerNavBar(),
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────────────────────────────────

  SliverAppBar _buildAppBar(String firstName) {
    return SliverAppBar(
      backgroundColor: AppColors.bgLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      expandedHeight: 96,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          color: AppColors.bgLight,
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good ${_timeGreeting()},',
                      style: GoogleFonts.jost(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.mutedLight,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      firstName,
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              _NotificationBell(),
            ],
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(
          height: 0.5,
          color: AppColors.borderLight,
        ),
      ),
    );
  }

  // ─── Earnings Card ────────────────────────────────────────────────────────

  Widget _buildEarningsCard() {
    return FutureBuilder<EarningsSummary>(
      future: _orderService.getEarningsSummary(),
      builder: (context, snap) {
        final earnings = snap.data ?? EarningsSummary.empty();
        return _EarningsCard(earnings: earnings, loading: !snap.hasData);
      },
    );
  }

  // ─── Order Stats ──────────────────────────────────────────────────────────

  Widget _buildOrderStatsRow() {
    return StreamBuilder<List<OrderModel>>(
      stream: _orderService.getAllOrdersForBakerStream(),
      builder: (context, snap) {
        final orders = snap.data ?? [];
        final pending = orders
            .where((o) => o.status == OrderStatus.pending)
            .length;
        final inProgress = orders
            .where((o) =>
        o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.inProgress)
            .length;

        return Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Pending',
                value: '$pending',
                sublabel: 'awaiting confirm',
                accent: AppColors.warning,
                accentBg: AppColors.warningBg,
                icon: _StatIcon.pending,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _StatCard(
                label: 'In Progress',
                value: '$inProgress',
                sublabel: 'being prepared',
                accent: AppColors.caramel,
                accentBg: const Color(0xFFFFF8F0),
                icon: _StatIcon.inProgress,
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Quick Actions ────────────────────────────────────────────────────────

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _QuickAction(
          label: 'New Item',
          sublabel: 'Add to menu',
          painter: _AddItemPainter(),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditItemScreen()))),
      _QuickAction(
          label: 'All Orders',
          sublabel: 'Manage queue',
          painter: _OrdersPainter(),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerOrdersScreen()))),
      _QuickAction(
          label: 'My Menu',
          sublabel: 'Edit items',
          painter: _MenuPainter(),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerMenuScreen()))),
      _QuickAction(
          label: 'Earnings',
          sublabel: 'View report',
          painter: _EarningsPainter(),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerEarningsScreen()))),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.55,
      ),
      itemCount: actions.length,
      itemBuilder: (context, i) => _QuickActionCard(action: actions[i]),
    );
  }

  // ─── Recent Orders ────────────────────────────────────────────────────────

  Widget _buildRecentOrders() {
    return StreamBuilder<List<OrderModel>>(
      stream: _orderService.getAllOrdersForBakerStream(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const _OrdersShimmer();
        }
        final orders = snap.data!.take(5).toList();
        if (orders.isEmpty) {
          return const _EmptyOrders();
        }
        return Column(
          children: orders
              .map((order) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OrderTile(order: order),
          ))
              .toList(),
        );
      },
    );
  }

  String _timeGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

// =============================================================================
// SHOP TOGGLE BAR
// =============================================================================

class _ShopToggleBar extends StatelessWidget {
  final bool isOpen;
  final ValueChanged<bool> onToggle;

  const _ShopToggleBar({required this.isOpen, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isOpen ? const Color(0xFFEAF5EE) : AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOpen
              ? AppColors.pistachio.withValues(alpha: 0.4)
              : AppColors.borderLight,
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOpen ? AppColors.pistachio : AppColors.mutedLight,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOpen ? 'Shop is Open' : 'Shop is Closed',
                  style: GoogleFonts.jost(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isOpen ? AppColors.pistachioDark : AppColors.inkLight,
                  ),
                ),
                Text(
                  isOpen
                      ? 'Accepting new orders'
                      : 'Not accepting orders right now',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    color: AppColors.mutedLight,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isOpen,
            onChanged: onToggle,
            activeColor: AppColors.pistachio,
            activeTrackColor: AppColors.pistachioLight,
            inactiveThumbColor: AppColors.mutedLight,
            inactiveTrackColor: AppColors.borderLight,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// EARNINGS CARD
// =============================================================================

class _EarningsCard extends StatelessWidget {
  final EarningsSummary earnings;
  final bool loading;

  const _EarningsCard({required this.earnings, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.inkLight,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Today's Earnings",
                style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.mutedDark,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1), width: 0.5),
                ),
                child: Text(
                  '${earnings.todayOrders} orders',
                  style: GoogleFonts.jost(
                    fontSize: 11,
                    color: AppColors.caramelLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          loading
              ? _shimmerBox(48, 160)
              : Text(
            '₹${_fmt(earnings.today)}',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            height: 0.5,
            color: Colors.white.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _MiniStat(
                label: 'This Week',
                value: '₹${_fmt(earnings.thisWeek)}',
              ),
              _VertDivider(),
              _MiniStat(
                label: 'This Month',
                value: '₹${_fmt(earnings.thisMonth)}',
              ),
              _VertDivider(),
              _MiniStat(
                label: 'All Time',
                value: '₹${_fmt(earnings.allTime)}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    return v.toInt().toString();
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 10, color: AppColors.mutedDark, letterSpacing: 0.2)),
          const SizedBox(height: 3),
          Text(value,
              style: GoogleFonts.jost(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.caramelLight)),
        ],
      ),
    );
  }
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
      width: 0.5, height: 28, color: Colors.white.withValues(alpha: 0.12));
}

// =============================================================================
// STAT CARDS (Pending / In Progress)
// =============================================================================

enum _StatIcon { pending, inProgress }

class _StatCard extends StatelessWidget {
  final String label, value, sublabel;
  final Color accent, accentBg;
  final _StatIcon icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.accent,
    required this.accentBg,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: CustomPaint(
                    size: const Size(18, 18),
                    painter: icon == _StatIcon.pending
                        ? _PendingIconPainter(color: accent)
                        : _InProgressIconPainter(color: accent),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          Text(value,
              style: GoogleFonts.jost(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkLight)),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkLight)),
          Text(sublabel,
              style: GoogleFonts.jost(fontSize: 11, color: AppColors.mutedLight)),
        ],
      ),
    );
  }
}

// =============================================================================
// QUICK ACTION CARD
// =============================================================================

class _QuickAction {
  final String label, sublabel;
  final CustomPainter painter;
  final VoidCallback onTap;
  _QuickAction(
      {required this.label, required this.sublabel, required this.painter, required this.onTap});
}

class _QuickActionCard extends StatelessWidget {
  final _QuickAction action;
  const _QuickActionCard({required this.action});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: action.onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.bgLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderLight, width: 0.5),
              ),
              child: Center(
                  child: CustomPaint(
                      size: const Size(16, 16), painter: action.painter)),
            ),
            const Spacer(),
            Text(action.label,
                style: GoogleFonts.jost(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkLight)),
            Text(action.sublabel,
                style: GoogleFonts.jost(fontSize: 10, color: AppColors.mutedLight)),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// ORDER TILE
// =============================================================================

class _OrderTile extends StatelessWidget {
  final OrderModel order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(order.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.bgLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                order.customerName.isNotEmpty ? order.customerName[0] : '?',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.caramel,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '#${order.orderNumber.split('-').last}',
                      style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkLight,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '₹${order.totalAmount.toInt()}',
                      style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      order.customerName,
                      style: GoogleFonts.jost(
                        fontSize: 11,
                        color: AppColors.mutedLight,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text('•', style: TextStyle(fontSize: 8)),
                    ),
                    Text(
                      order.statusLabel,
                      style: GoogleFonts.jost(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded,
              size: 20, color: AppColors.borderDark),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.confirmed:
      case OrderStatus.inProgress:
        return AppColors.caramel;
      case OrderStatus.readyForPickup:
      case OrderStatus.outForDelivery:
        return AppColors.pistachio;
      case OrderStatus.delivered:
        return AppColors.pistachioDark;
      case OrderStatus.cancelled:
        return AppColors.error;
      default:
        return AppColors.mutedLight;
    }
  }
}

// =============================================================================
// HELPERS & PAINTERS
// =============================================================================

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: GoogleFonts.cormorantGaramond(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.inkLight,
      letterSpacing: 0.3,
    ),
  );
}

class _NotificationBell extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.borderLight, width: 0.8),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.notifications_none_rounded,
            size: 20, color: AppColors.inkLight),
        Positioned(
          top: 10,
          right: 11,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.rose,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}

class _BakerNavBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border:
        Border(top: BorderSide(color: AppColors.borderLight, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavIcon(icon: Icons.dashboard_rounded, label: 'Dashboard', active: true, onTap: () {}),
          _NavIcon(icon: Icons.shopping_bag_outlined, label: 'Orders', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerOrdersScreen()))),
          _NavIcon(icon: Icons.restaurant_menu_rounded, label: 'Menu', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerMenuScreen()))),
          _NavIcon(icon: Icons.calendar_today_outlined, label: 'Schedule', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerScheduleScreen()))),
          _NavIcon(icon: Icons.person_outline_rounded, label: 'Profile', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BakerProfileScreen()))),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavIcon({required this.icon, required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              size: 22, color: active ? AppColors.caramel : AppColors.mutedLight),
          const SizedBox(height: 4),
          Text(label,
              style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? AppColors.caramel : AppColors.mutedLight)),
        ],
      ),
    );
  }
}

// --- Icons ---
class _PendingIconPainter extends CustomPainter {
  final Color color;
  _PendingIconPainter({required this.color});
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(s.width * 0.5, s.height * 0.5), s.width * 0.4, p);
    canvas.drawLine(Offset(s.width * 0.5, s.height * 0.5),
        Offset(s.width * 0.5, s.height * 0.25), p);
    canvas.drawLine(Offset(s.width * 0.5, s.height * 0.5),
        Offset(s.width * 0.75, s.height * 0.5), p);
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

class _InProgressIconPainter extends CustomPainter {
  final Color color;
  _InProgressIconPainter({required this.color});
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
        Path()
          ..moveTo(s.width * 0.1, s.height * 0.8)
          ..lineTo(s.width * 0.9, s.height * 0.8),
        p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width * 0.2, s.height * 0.2, s.width * 0.6, s.height * 0.5),
            const Radius.circular(2)),
        p);
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

// --- Quick Action Icons ---
class _AddItemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.caramel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(s.width * 0.5, s.height * 0.2), Offset(s.width * 0.5, s.height * 0.8), p);
    canvas.drawLine(
        Offset(s.width * 0.2, s.height * 0.5), Offset(s.width * 0.8, s.height * 0.5), p);
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

class _OrdersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.caramel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawRect(Rect.fromLTWH(s.width * 0.2, s.height * 0.2, s.width * 0.6, s.height * 0.6), p);
    canvas.drawLine(
        Offset(s.width * 0.35, s.height * 0.4), Offset(s.width * 0.65, s.height * 0.4), p);
    canvas.drawLine(
        Offset(s.width * 0.35, s.height * 0.6), Offset(s.width * 0.65, s.height * 0.6), p);
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

class _MenuPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.caramel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
        Path()
          ..moveTo(s.width * 0.3, s.height * 0.2)
          ..lineTo(s.width * 0.3, s.height * 0.8)
          ..moveTo(s.width * 0.5, s.height * 0.35)
          ..lineTo(s.width * 0.8, s.height * 0.35)
          ..moveTo(s.width * 0.5, s.height * 0.65)
          ..lineTo(s.width * 0.8, s.height * 0.65),
        p);
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

class _EarningsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.caramel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
        Path()
          ..moveTo(s.width * 0.2, s.height * 0.7)
          ..lineTo(s.width * 0.4, s.height * 0.4)
          ..lineTo(s.width * 0.6, s.height * 0.6)
          ..lineTo(s.width * 0.8, s.height * 0.2),
        p);
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

// --- Empty / Loading states ---
class _OrdersShimmer extends StatelessWidget {
  const _OrdersShimmer();
  @override
  Widget build(BuildContext context) => Column(
      children: List.generate(3, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _shimmerBox(72, double.infinity))));
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text('No recent orders',
              style: GoogleFonts.jost(fontSize: 13, color: AppColors.mutedLight))));
}

Widget _shimmerBox(double h, double w) => Container(
  height: h, width: w,
  decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)),
);
