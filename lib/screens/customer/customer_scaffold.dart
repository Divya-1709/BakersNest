// =============================================================================
// CUSTOMER SCAFFOLD — Bottom Nav Shell
// Wraps all 5 customer tabs in an IndexedStack so state is preserved.
// Place at: lib/screens/customer/customer_scaffold.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'order_history_screen.dart';
import 'profile_screen.dart';

class CustomerScaffold extends StatefulWidget {
  /// Pass [initialIndex] to open on a specific tab (e.g. 2 = Cart).
  final int initialIndex;
  const CustomerScaffold({super.key, this.initialIndex = 0});

  @override
  State<CustomerScaffold> createState() => _CustomerScaffoldState();
}

class _CustomerScaffoldState extends State<CustomerScaffold>
    with TickerProviderStateMixin {
  late int _currentIndex;

  // One AnimationController per tab for the icon pop
  late List<AnimationController> _iconCtrlList;
  late List<Animation<double>> _iconScaleList;

  // IndexedStack keeps all tabs alive — no rebuilds on switch
  final List<Widget> _pages = const [
    _HomeTab(),
    _SearchTab(),
    CartScreen(),
    OrderHistoryScreen(),
    ProfileScreen(),
  ];

  static const _tabMeta = [
    (Icons.home_rounded, Icons.home_outlined, 'Home'),
    (Icons.search_rounded, Icons.search_outlined, 'Search'),
    (Icons.shopping_bag_rounded, Icons.shopping_bag_outlined, 'Cart'),
    (Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Orders'),
    (Icons.person_rounded, Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    _iconCtrlList = List.generate(
      _tabMeta.length,
          (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 180),
      ),
    );

    _iconScaleList = _iconCtrlList.map((ctrl) {
      return TweenSequence<double>([
        TweenSequenceItem(
            tween: Tween(begin: 1.0, end: 1.22)
                .chain(CurveTween(curve: Curves.easeOut)),
            weight: 50),
        TweenSequenceItem(
            tween: Tween(begin: 1.22, end: 1.0)
                .chain(CurveTween(curve: Curves.easeIn)),
            weight: 50),
      ]).animate(ctrl);
    }).toList();

    // Initialize cart stream
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<CartProvider>().initCart(auth.user!.uid);
      }
    });
  }

  @override
  void dispose() {
    for (final c in _iconCtrlList) {
      c.dispose();
    }
    super.dispose();
  }

  void _onTabTap(int index) {
    if (index == _currentIndex) return;
    _iconCtrlList[index].forward(from: 0);
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
        bottomNavigationBar: _buildNavBar(),
      ),
    );
  }

  Widget _buildNavBar() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        return Container(
          height: 72 + MediaQuery.of(context).padding.bottom,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            border: const Border(
              top: BorderSide(color: AppColors.borderLight, width: 0.5),
            ),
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
                children: List.generate(_tabMeta.length, (i) {
                  final meta = _tabMeta[i];
                  final isActive = _currentIndex == i;
                  // Show cart badge on Cart tab
                  final showBadge = i == 2 && cart.itemCount > 0;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onTabTap(i),
                      child: SizedBox(
                        height: 72,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Icon with scale pop + optional badge
                            AnimatedBuilder(
                              animation: _iconScaleList[i],
                              builder: (_, child) => Transform.scale(
                                scale: _iconScaleList[i].value,
                                child: child,
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // Active indicator pill behind icon
                                  AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                    width: isActive ? 40 : 0,
                                    height: isActive ? 32 : 0,
                                    decoration: BoxDecoration(
                                      color: AppColors.caramel
                                          .withValues(alpha: 0.12),
                                      borderRadius:
                                      BorderRadius.circular(10),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 40,
                                    height: 32,
                                    child: Icon(
                                      isActive ? meta.$1 : meta.$2,
                                      size: 22,
                                      color: isActive
                                          ? AppColors.caramel
                                          : AppColors.mutedLight,
                                    ),
                                  ),
                                  // Cart badge
                                  if (showBadge)
                                    Positioned(
                                      top: -2,
                                      right: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: AppColors.caramel,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color:
                                              AppColors.surfaceLight,
                                              width: 1.5),
                                        ),
                                        child: Text(
                                          '${cart.itemCount > 9 ? '9+' : cart.itemCount}',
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
                              child: Text(meta.$3),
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
      },
    );
  }
}

// =============================================================================
// TAB WRAPPERS
// Home already has its own Scaffold — wrap in a plain widget so IndexedStack
// works correctly. Search tab opens inline search inside Home.
// =============================================================================

/// Wraps CustomerHomeScreen — removed the old _CustomerNavBar inside it
/// (see note below about home_screen.dart edit needed).
class _HomeTab extends StatelessWidget {
  const _HomeTab();
  @override
  Widget build(BuildContext context) => const CustomerHomeScreen();
}

/// Search tab: opens a full-screen search overlay inside Home's scaffold.
/// For now it just triggers the home screen search — in a future iteration
/// this can be a dedicated SearchScreen.
class _SearchTab extends StatelessWidget {
  const _SearchTab();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceLight,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Search',
          style: GoogleFonts.cormorantGaramond(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.inkLight,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.borderLight),
        ),
      ),
      body: Center(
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
              child: const Icon(Icons.search_rounded,
                  size: 32, color: AppColors.caramel),
            ),
            const SizedBox(height: 16),
            Text(
              'Search Products',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Use the search icon on Home\nto find your favourite bakes',
              textAlign: TextAlign.center,
              style: GoogleFonts.jost(
                fontSize: 13,
                color: AppColors.mutedLight,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}