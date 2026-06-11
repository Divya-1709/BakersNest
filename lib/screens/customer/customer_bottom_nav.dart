// =============================================================================
// CUSTOM BOTTOM NAV — Reusable
// Used by CustomerScaffold and BakerScaffold.
// Place at: lib/widgets/custom_bottom_nav.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

/// A single nav item definition.
class BottomNavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final String? badge; // optional badge text (e.g. cart count)

  const BottomNavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    this.badge,
  });
}

/// Stateless, fully controlled bottom nav.
/// Parent holds [currentIndex] and reacts to [onTap].
class CustomBottomNav extends StatefulWidget {
  final List<BottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<CustomBottomNav> createState() => _CustomBottomNavState();
}

class _CustomBottomNavState extends State<CustomBottomNav>
    with TickerProviderStateMixin {
  late List<AnimationController> _ctrlList;
  late List<Animation<double>> _scaleList;

  @override
  void initState() {
    super.initState();
    _buildAnimations();
  }

  void _buildAnimations() {
    _ctrlList = List.generate(
      widget.items.length,
          (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      ),
    );

    _scaleList = _ctrlList.map((ctrl) {
      return TweenSequence<double>([
        TweenSequenceItem(
            tween: Tween(begin: 1.0, end: 1.24)
                .chain(CurveTween(curve: Curves.easeOut)),
            weight: 50),
        TweenSequenceItem(
            tween: Tween(begin: 1.24, end: 1.0)
                .chain(CurveTween(curve: Curves.easeIn)),
            weight: 50),
      ]).animate(ctrl);
    }).toList();
  }

  @override
  void dispose() {
    for (final c in _ctrlList) c.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (index == widget.currentIndex) return;
    _ctrlList[index].forward(from: 0);
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        border:
        const Border(top: BorderSide(color: AppColors.borderLight, width: 0.5)),
        boxShadow: [
          BoxShadow(
            color: AppColors.inkLight.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: List.generate(widget.items.length, (i) {
              final item = widget.items[i];
              final isActive = widget.currentIndex == i;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _handleTap(i),
                  child: SizedBox(
                    height: 72,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _scaleList[i],
                          builder: (_, child) => Transform.scale(
                            scale: _scaleList[i].value,
                            child: child,
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              // Pill highlight
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                                width: isActive ? 40 : 0,
                                height: isActive ? 32 : 0,
                                decoration: BoxDecoration(
                                  color: AppColors.caramel
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              SizedBox(
                                width: 40,
                                height: 32,
                                child: Icon(
                                  isActive
                                      ? item.activeIcon
                                      : item.inactiveIcon,
                                  size: 22,
                                  color: isActive
                                      ? AppColors.caramel
                                      : AppColors.mutedLight,
                                ),
                              ),
                              // Badge
                              if (item.badge != null && item.badge!.isNotEmpty)
                                Positioned(
                                  top: -2,
                                  right: -2,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: AppColors.caramel,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: AppColors.surfaceLight,
                                          width: 1.5),
                                    ),
                                    child: Text(
                                      item.badge!,
                                      style: GoogleFonts.jost(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: GoogleFonts.jost(
                            fontSize: 10,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isActive
                                ? AppColors.caramel
                                : AppColors.mutedLight,
                          ),
                          child: Text(item.label),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}