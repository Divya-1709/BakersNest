// =============================================================================
// BAKER EARNINGS SCREEN
// Full earnings breakdown — today / week / month / all-time
// Charts, top products, order history breakdown
// Place at: lib/screens/baker/earnings_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/order_provider.dart';
import '../../services/order_service.dart';
import '../../models/order_model.dart';

class BakerEarningsScreen extends StatefulWidget {
  const BakerEarningsScreen({super.key});

  @override
  State<BakerEarningsScreen> createState() => _BakerEarningsScreenState();
}

class _BakerEarningsScreenState extends State<BakerEarningsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  int _selectedPeriod = 0; // 0=Today, 1=Week, 2=Month, 3=All Time
  final _periods = ['Today', 'This Week', 'This Month', 'All Time'];

  final OrderService _orderService = OrderService();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().loadEarningsSummary();
      _animCtrl.forward();
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Consumer<OrderProvider>(
              builder: (context, provider, _) {
                final summary = provider.earningsSummary;
                final loading = provider.isLoading && summary == null;

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    _buildAppBar(),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const SizedBox(height: 16),
                          _buildPeriodSelector(),
                          const SizedBox(height: 20),
                          _buildMainEarningsCard(summary, loading),
                          const SizedBox(height: 20),
                          _buildStatsGrid(summary, loading),
                          const SizedBox(height: 24),
                          _buildEarningsChart(provider.bakerOrders),
                          const SizedBox(height: 24),
                          _buildTopProductsSection(provider.bakerOrders),
                          const SizedBox(height: 24),
                          _buildOrderBreakdown(provider.bakerOrders),
                        ]),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────
  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      backgroundColor: AppColors.bgLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 15, color: AppColors.inkLight),
        ),
      ),
      title: Text(
        'Earnings',
        style: GoogleFonts.cormorantGaramond(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.inkLight,
        ),
      ),
      centerTitle: false,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.borderLight),
      ),
    );
  }

  // ── Period Selector ────────────────────────────────────────────────────────
  Widget _buildPeriodSelector() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: _periods.asMap().entries.map((e) {
          final i = e.key;
          final label = e.value;
          final isSelected = _selectedPeriod == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedPeriod = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.inkLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Center(
                  child: Text(
                    label,
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? Colors.white : AppColors.mutedLight,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Main Earnings Card ─────────────────────────────────────────────────────
  Widget _buildMainEarningsCard(EarningsSummary? summary, bool loading) {
    final amount = _getAmountForPeriod(summary);
    final orders = _getOrdersForPeriod(summary);
    final prevAmount = _getPrevAmountForPeriod(summary);
    final growth = prevAmount > 0
        ? ((amount - prevAmount) / prevAmount * 100)
        : 0.0;
    final isPositive = growth >= 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.inkLight,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.all(26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _periods[_selectedPeriod],
                style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.mutedDark,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              if (!loading && prevAmount > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPositive
                        ? AppColors.successBgDark
                        : AppColors.errorBgDark,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        size: 11,
                        color: isPositive
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${growth.abs().toStringAsFixed(1)}%',
                        style: GoogleFonts.jost(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isPositive
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          loading
              ? _shimmerBox(52, 180)
              : Text(
            '₹${_formatAmount(amount)}',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 48,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            loading ? '— orders' : '$orders orders completed',
            style: GoogleFonts.jost(
              fontSize: 13,
              color: AppColors.mutedDark,
            ),
          ),
          const SizedBox(height: 20),
          Container(height: 0.5, color: Colors.white.withValues(alpha: 0.12)),
          const SizedBox(height: 16),
          // 4 mini period stats in a row
          Row(
            children: [
              _MiniPeriodStat(
                  label: 'Today',
                  value: '₹${_formatAmount(summary?.today ?? 0)}',
                  isSelected: _selectedPeriod == 0,
                  onTap: () => setState(() => _selectedPeriod = 0)),
              _VertDivider(),
              _MiniPeriodStat(
                  label: 'Week',
                  value: '₹${_formatAmount(summary?.thisWeek ?? 0)}',
                  isSelected: _selectedPeriod == 1,
                  onTap: () => setState(() => _selectedPeriod = 1)),
              _VertDivider(),
              _MiniPeriodStat(
                  label: 'Month',
                  value: '₹${_formatAmount(summary?.thisMonth ?? 0)}',
                  isSelected: _selectedPeriod == 2,
                  onTap: () => setState(() => _selectedPeriod = 2)),
              _VertDivider(),
              _MiniPeriodStat(
                  label: 'Total',
                  value: '₹${_formatAmount(summary?.allTime ?? 0)}',
                  isSelected: _selectedPeriod == 3,
                  onTap: () => setState(() => _selectedPeriod = 3)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Stats Grid ─────────────────────────────────────────────────────────────
  Widget _buildStatsGrid(EarningsSummary? summary, bool loading) {
    final orders = summary?.totalOrders ?? 0;
    final delivered = summary?.totalOrders ?? 0;
    final avgOrder = delivered > 0 ? (summary?.allTime ?? 0) / delivered : 0.0;

    final stats = [
      _StatItem(
        label: 'Total Orders',
        value: loading ? '—' : '$orders',
        sublabel: 'all time',
        color: AppColors.caramel,
        bg: const Color(0xFFFFF8F0),
        icon: Icons.shopping_bag_outlined,
      ),
      _StatItem(
        label: 'Avg Order',
        value: loading ? '—' : '₹${avgOrder.toInt()}',
        sublabel: 'per order',
        color: AppColors.rose,
        bg: AppColors.surfacePinkLight,
        icon: Icons.analytics_outlined,
      ),
      _StatItem(
        label: 'Today\'s Orders',
        value: loading ? '—' : '${summary?.todayOrders ?? 0}',
        sublabel: 'completed',
        color: AppColors.pistachio,
        bg: AppColors.pistachioLight,
        icon: Icons.today_outlined,
      ),
      _StatItem(
        label: 'Best Day',
        value: loading ? '—' : '₹${_formatAmount(summary?.thisWeek ?? 0)}',
        sublabel: 'this week',
        color: const Color(0xFF7B6CF6),
        bg: const Color(0xFFF0EEFF),
        icon: Icons.star_outline_rounded,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemCount: stats.length,
      itemBuilder: (_, i) => _StatCard(stat: stats[i]),
    );
  }

  // ── Earnings Bar Chart ─────────────────────────────────────────────────────
  Widget _buildEarningsChart(List<OrderModel> orders) {
    // Build last 7 days data
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      final dayOrders = orders.where((o) {
        return o.status == OrderStatus.delivered &&
            o.createdAt.year == day.year &&
            o.createdAt.month == day.month &&
            o.createdAt.day == day.day;
      });
      final total = dayOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
      return _DayData(
        label: _dayLabel(day),
        amount: total,
        isToday: i == 6,
      );
    });

    final maxAmount =
    days.map((d) => d.amount).reduce((a, b) => a > b ? a : b);

    return _SectionCard(
      title: 'Last 7 Days',
      child: SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: days.map((day) {
            final frac = maxAmount > 0 ? day.amount / maxAmount : 0.0;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (day.isToday && day.amount > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '₹${_formatAmount(day.amount)}',
                          style: GoogleFonts.jost(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: AppColors.caramel,
                          ),
                        ),
                      ),
                    AnimatedContainer(
                      duration: Duration(milliseconds: 500 + days.indexOf(day) * 60),
                      curve: Curves.easeOut,
                      height: frac > 0 ? (frac * 100).clamp(4, 100) : 4,
                      decoration: BoxDecoration(
                        color: day.isToday
                            ? AppColors.caramel
                            : day.amount > 0
                            ? AppColors.caramelLight
                            : AppColors.borderLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      day.label,
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: day.isToday
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: day.isToday
                            ? AppColors.caramel
                            : AppColors.mutedLight,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Top Products ───────────────────────────────────────────────────────────
  Widget _buildTopProductsSection(List<OrderModel> orders) {
    // Aggregate product sales from delivered orders
    final Map<String, _ProductSales> productMap = {};
    for (final order in orders) {
      if (order.status != OrderStatus.delivered) continue;
      for (final item in order.items) {
        final existing = productMap[item.productId];
        if (existing != null) {
          productMap[item.productId] = _ProductSales(
            name: item.productName,
            quantity: existing.quantity + item.quantity,
            revenue: existing.revenue + item.lineTotal,
          );
        } else {
          productMap[item.productId] = _ProductSales(
            name: item.productName,
            quantity: item.quantity,
            revenue: item.lineTotal,
          );
        }
      }
    }

    final topProducts = productMap.values.toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));
    final top5 = topProducts.take(5).toList();
    final maxRevenue =
    top5.isEmpty ? 1.0 : top5.first.revenue;

    return _SectionCard(
      title: 'Top Selling Items',
      child: top5.isEmpty
          ? _EmptyState(label: 'No sales data yet')
          : Column(
        children: top5.asMap().entries.map((e) {
          final i = e.key;
          final product = e.value;
          final frac = product.revenue / maxRevenue;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: i == 0
                            ? AppColors.caramel
                            : AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: GoogleFonts.jost(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: i == 0
                                ? Colors.white
                                : AppColors.mutedLight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        product.name,
                        style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${product.quantity} sold',
                      style: GoogleFonts.jost(
                        fontSize: 11,
                        color: AppColors.mutedLight,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '₹${_formatAmount(product.revenue)}',
                      style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 4,
                    backgroundColor: AppColors.borderLight,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      i == 0 ? AppColors.caramel : AppColors.caramelLight,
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

  // ── Order Breakdown ────────────────────────────────────────────────────────
  Widget _buildOrderBreakdown(List<OrderModel> orders) {
    final delivered =
        orders.where((o) => o.status == OrderStatus.delivered).length;
    final cancelled =
        orders.where((o) => o.status == OrderStatus.cancelled).length;
    final active = orders
        .where((o) =>
    o.status != OrderStatus.delivered &&
        o.status != OrderStatus.cancelled)
        .length;
    final total = orders.length;

    final deliveredPct = total > 0 ? delivered / total : 0.0;
    final cancelledPct = total > 0 ? cancelled / total : 0.0;
    final activePct = total > 0 ? active / total : 0.0;

    return _SectionCard(
      title: 'Order Breakdown',
      child: total == 0
          ? _EmptyState(label: 'No orders yet')
          : Column(
        children: [
          // Segmented bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  Flexible(
                    flex: (deliveredPct * 100).toInt(),
                    child: Container(color: AppColors.success),
                  ),
                  Flexible(
                    flex: (activePct * 100).toInt(),
                    child: Container(color: AppColors.caramel),
                  ),
                  Flexible(
                    flex: (cancelledPct * 100).toInt(),
                    child: Container(color: AppColors.error),
                  ),
                  if (total == 0)
                    Expanded(
                        child: Container(color: AppColors.borderLight)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _BreakdownItem(
                label: 'Delivered',
                count: delivered,
                pct: deliveredPct,
                color: AppColors.success,
              ),
              _BreakdownItem(
                label: 'Active',
                count: active,
                pct: activePct,
                color: AppColors.caramel,
              ),
              _BreakdownItem(
                label: 'Cancelled',
                count: cancelled,
                pct: cancelledPct,
                color: AppColors.error,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  double _getAmountForPeriod(EarningsSummary? s) {
    if (s == null) return 0;
    switch (_selectedPeriod) {
      case 0: return s.today;
      case 1: return s.thisWeek;
      case 2: return s.thisMonth;
      default: return s.allTime;
    }
  }

  int _getOrdersForPeriod(EarningsSummary? s) {
    if (s == null) return 0;
    switch (_selectedPeriod) {
      case 0: return s.todayOrders;
      default: return s.totalOrders;
    }
  }

  double _getPrevAmountForPeriod(EarningsSummary? s) {
    if (s == null) return 0;
    // Simple comparison: today vs week/7, week vs month/4
    switch (_selectedPeriod) {
      case 0: return s.thisWeek / 7;
      case 1: return s.thisMonth / 4;
      default: return 0;
    }
  }

  String _formatAmount(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    return v.toInt().toString();
  }

  String _dayLabel(DateTime day) {
    const labels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    return labels[day.weekday - 1];
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.cormorantGaramond(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.inkLight,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _StatItem {
  final String label, value, sublabel;
  final Color color, bg;
  final IconData icon;
  const _StatItem({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.color,
    required this.bg,
    required this.icon,
  });
}

class _StatCard extends StatelessWidget {
  final _StatItem stat;
  const _StatCard({required this.stat});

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
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: stat.bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(stat.icon, size: 17, color: stat.color),
          ),
          const Spacer(),
          Text(
            stat.value,
            style: GoogleFonts.jost(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.inkLight,
            ),
          ),
          Text(
            stat.label,
            style: GoogleFonts.jost(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.inkLight,
            ),
          ),
          Text(
            stat.sublabel,
            style: GoogleFonts.jost(fontSize: 10, color: AppColors.mutedLight),
          ),
        ],
      ),
    );
  }
}

class _MiniPeriodStat extends StatelessWidget {
  final String label, value;
  final bool isSelected;
  final VoidCallback onTap;
  const _MiniPeriodStat(
      {required this.label,
        required this.value,
        required this.isSelected,
        required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.jost(
                fontSize: 10,
                color: isSelected ? AppColors.caramelLight : AppColors.mutedDark,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.ink2Dark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
      width: 0.5, height: 28, color: Colors.white.withValues(alpha: 0.12));
}

class _BreakdownItem extends StatelessWidget {
  final String label;
  final int count;
  final double pct;
  final Color color;
  const _BreakdownItem(
      {required this.label,
        required this.count,
        required this.pct,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight)),
              Text('$count (${(pct * 100).toInt()}%)',
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkLight)),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String label;
  const _EmptyState({required this.label});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(label,
          style: GoogleFonts.jost(
              fontSize: 13, color: AppColors.mutedLight)),
    ),
  );
}

class _DayData {
  final String label;
  final double amount;
  final bool isToday;
  const _DayData(
      {required this.label, required this.amount, required this.isToday});
}

class _ProductSales {
  final String name;
  final int quantity;
  final double revenue;
  const _ProductSales(
      {required this.name, required this.quantity, required this.revenue});
}

Widget _shimmerBox(double h, double w) => Container(
  height: h,
  width: w,
  decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12)),
);