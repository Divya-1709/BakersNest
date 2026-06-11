// =============================================================================
// CUSTOMER HOME SCREEN
// Luxury editorial feel — Cormorant Garamond headers, Jost body,
// Caramel / Rose / Pink palette, animated staggered reveals
// Place at: lib/screens/customer/home_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';
import '../../widgets/product_card.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _masterCtrl;
  late AnimationController _searchCtrl;
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchTextCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  bool _searchActive = false;
  bool _scrolled = false;
  String? _selectedCategoryId;

  // Staggered animation helpers
  late List<Animation<double>> _sectionFades;
  late List<Animation<Offset>> _sectionSlides;

  @override
  void initState() {
    super.initState();

    _masterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _searchCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));

    // 6 sections stagger
    _sectionFades = List.generate(
      6,
          (i) => Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _masterCtrl,
          curve: Interval(i * 0.1, i * 0.1 + 0.4, curve: Curves.easeOut),
        ),
      ),
    );
    _sectionSlides = List.generate(
      6,
          (i) =>
          Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(
            CurvedAnimation(
              parent: _masterCtrl,
              curve: Interval(i * 0.1, i * 0.1 + 0.4, curve: Curves.easeOut),
            ),
          ),
    );

    _scrollCtrl.addListener(() {
      final isScrolled = _scrollCtrl.offset > 10;
      if (isScrolled != _scrolled) setState(() => _scrolled = isScrolled);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().initHomeData();
      _masterCtrl.forward();
    });
  }

  @override
  void dispose() {
    _masterCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    _searchTextCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _activateSearch() {
    setState(() => _searchActive = true);
    _searchCtrl.forward();
    _searchFocus.requestFocus();
  }

  void _deactivateSearch() {
    setState(() => _searchActive = false);
    _searchCtrl.reverse();
    _searchFocus.unfocus();
    _searchTextCtrl.clear();
    context.read<ProductProvider>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: Stack(
          children: [
            // ── Decorative grain overlay ───────────────────────────────
            Positioned.fill(child: _GrainOverlay()),

            // ── Main scroll ───────────────────────────────────────────
            CustomScrollView(
              controller: _scrollCtrl,
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildSliverAppBar(),
                SliverToBoxAdapter(child: _buildSearchBar()),
                SliverToBoxAdapter(child: _buildBody()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Sliver App Bar ─────────────────────────────────────────────────────────
  SliverAppBar _buildSliverAppBar() {
    final auth = context.watch<AuthProvider>();
    final name = auth.user?.name ?? 'there';
    final firstName = name.split(' ').first;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return SliverAppBar(
      backgroundColor: AppColors.bgLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      expandedHeight: 108,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: AppColors.bgLight,
            border: _scrolled
                ? const Border(
                bottom:
                BorderSide(color: AppColors.borderLight, width: 0.5))
                : null,
          ),
          padding: const EdgeInsets.fromLTRB(22, 58, 22, 0),
          child: FadeTransition(
            opacity: _sectionFades[0],
            child: SlideTransition(
              position: _sectionSlides[0],
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: GoogleFonts.jost(
                            fontSize: 12,
                            color: AppColors.mutedLight,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 1),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '$firstName ',
                                style: GoogleFonts.cormorantGaramond(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkLight,
                                  height: 1.1,
                                ),
                              ),
                              TextSpan(
                                text: '✦',
                                style: GoogleFonts.cormorantGaramond(
                                  fontSize: 18,
                                  color: AppColors.caramel,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      _AppBarBtn(
                        icon: Icons.search_rounded,
                        onTap: _activateSearch,
                      ),
                      const SizedBox(width: 10),
                      Consumer<CartProvider>(
                        builder: (_, cart, __) => _AppBarBtn(
                          icon: Icons.shopping_bag_outlined,
                          badge:
                          cart.itemCount > 0 ? '${cart.itemCount}' : null,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const CartScreen()),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: _scrolled ? 0.5 : 0,
          color: AppColors.borderLight,
        ),
      ),
    );
  }

  // ── Search bar (animated overlay) ─────────────────────────────────────────
  Widget _buildSearchBar() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: _searchActive
          ? Container(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        color: AppColors.bgLight,
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.caramel.withValues(alpha: 0.5),
                      width: 1.2),
                ),
                child: TextField(
                  controller: _searchTextCtrl,
                  focusNode: _searchFocus,
                  style: GoogleFonts.jost(
                      fontSize: 14, color: AppColors.inkLight),
                  decoration: InputDecoration(
                    hintText: 'Search cakes, cookies, breads...',
                    hintStyle: GoogleFonts.jost(
                        fontSize: 13, color: AppColors.hintLight),
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 18, color: AppColors.caramel),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                  ),
                  onChanged: (q) =>
                      context.read<ProductProvider>().searchProducts(q),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _deactivateSearch,
              child: Text('Cancel',
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      color: AppColors.caramel,
                      fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      )
          : const SizedBox.shrink(),
    );
  }

  // ── Body ───────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        if (provider.errorMessage != null) {
          return _buildErrorState(provider);
        }

        // Search results
        if (_searchActive && _searchTextCtrl.text.isNotEmpty) {
          return _buildSearchResults(provider);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero banner
            FadeTransition(
              opacity: _sectionFades[0],
              child: SlideTransition(
                position: _sectionSlides[0],
                child: _buildHeroBanner(),
              ),
            ),

            // Category pills
            FadeTransition(
              opacity: _sectionFades[1],
              child: SlideTransition(
                position: _sectionSlides[1],
                child: _buildCategoryStrip(provider),
              ),
            ),

            // Featured / selected category
            FadeTransition(
              opacity: _sectionFades[2],
              child: SlideTransition(
                position: _sectionSlides[2],
                child: _selectedCategoryId != null
                    ? _buildCategoryProducts(provider)
                    : _buildFeaturedSection(provider),
              ),
            ),

            // Best Sellers
            if (_selectedCategoryId == null)
              FadeTransition(
                opacity: _sectionFades[3],
                child: SlideTransition(
                  position: _sectionSlides[3],
                  child: _buildBestSellersSection(provider),
                ),
              ),

            // New Arrivals
            if (_selectedCategoryId == null)
              FadeTransition(
                opacity: _sectionFades[4],
                child: SlideTransition(
                  position: _sectionSlides[4],
                  child: _buildNewArrivalsSection(provider),
                ),
              ),

            const SizedBox(height: 100),
          ],
        );
      },
    );
  }

  Widget _buildErrorState(ProductProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppColors.mutedLight),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.errorMessage ?? 'Unable to connect to server',
              textAlign: TextAlign.center,
              style:
              GoogleFonts.jost(fontSize: 13, color: AppColors.mutedLight),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => provider.initHomeData(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.caramel,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child:
              Text('Retry', style: GoogleFonts.jost(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Hero Banner — FULL WIDTH ───────────────────────────────────────────────
  Widget _buildHeroBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.inkLight,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Decorative arcs ────────────────────────────────────────
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.caramel.withValues(alpha: 0.15),
              ),
            ),
          ),
          Positioned(
            right: -10,
            top: 20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.caramel.withValues(alpha: 0.10),
              ),
            ),
          ),
          Positioned(
            right: 60,
            bottom: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.rose.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.rose.withValues(alpha: 0.06),
              ),
            ),
          ),

          // ── Content ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.caramel.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.caramel.withValues(alpha: 0.4),
                        width: 0.5),
                  ),
                  child: Text(
                    'FRESHLY BAKED · TODAY',
                    style: GoogleFonts.jost(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: AppColors.caramelLight,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Crafted with\nlove & butter',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _activateSearch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.caramel,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Browse Menu',
                      style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Large watermark initials — spread across right half ────
          Positioned(
            right: -10,
            top: 0,
            bottom: 0,
            child: Center(
              child: Text(
                'BN',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 120,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.05),
                  letterSpacing: 8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Category Strip — LARGER IMAGES ────────────────────────────────────────
  Widget _buildCategoryStrip(ProductProvider provider) {
    final categories = provider.categories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
          child: _SectionHeader(title: 'Categories'),
        ),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: categories.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              if (i == 0) {
                return _CategoryPill(
                  label: 'All',
                  emoji: '✦',
                  isSelected: _selectedCategoryId == null,
                  onTap: () {
                    setState(() => _selectedCategoryId = null);
                    provider.selectCategory(null);
                  },
                );
              }

              if (categories.isEmpty) return const SizedBox.shrink();

              final cat = categories[i - 1];
              return _CategoryPill(
                label: cat.name,
                emoji: cat.iconEmoji,
                imageUrl: cat.imageUrl,
                isSelected: _selectedCategoryId == cat.id,
                onTap: () {
                  setState(() => _selectedCategoryId = cat.id);
                  provider.selectCategory(cat.id);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Featured Section ───────────────────────────────────────────────────────
  Widget _buildFeaturedSection(ProductProvider provider) {
    final products = provider.featuredProducts;
    if (products.isEmpty && !provider.isLoading) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
          child: _SectionHeader(
            title: 'Featured',
            subtitle: 'Our finest selections',
          ),
        ),
        SizedBox(
          height: 260,
          child: products.isEmpty
              ? _buildProductShimmerRow()
              : ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => ProductCard(
              product: products[i],
              mode: ProductCardMode.horizontal,
              onTap: () => _openProduct(products[i]),
            ),
          ),
        ),
      ],
    );
  }

  // ── Best Sellers ───────────────────────────────────────────────────────────
  Widget _buildBestSellersSection(ProductProvider provider) {
    final products = provider.bestSellers;
    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
          child: _SectionHeader(
            title: 'Best Sellers',
            subtitle: 'Most loved by customers',
            accentColor: AppColors.rose,
          ),
        ),
        SizedBox(
          height: 260, // Increased height to give breathing room
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => ProductCard(
              product: products[i],
              mode: ProductCardMode.horizontal, // Fixed: must use horizontal mode for ListView
              badge: 'Best Seller',
              badgeColor: AppColors.rose,
              onTap: () => _openProduct(products[i]),
            ),
          ),
        ),
      ],
    );
  }

  // ── New Arrivals ───────────────────────────────────────────────────────────
  Widget _buildNewArrivalsSection(ProductProvider provider) {
    final products = provider.newArrivals;
    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
          child: _SectionHeader(
            title: 'New Arrivals',
            subtitle: 'Fresh from the oven',
            accentColor: AppColors.pistachio,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.68, // Made slightly taller to avoid overflow
            ),
            itemCount: products.length > 6 ? 6 : products.length,
            itemBuilder: (_, i) => ProductCard(
              product: products[i],
              mode: ProductCardMode.grid,
              badge: 'New',
              badgeColor: AppColors.pistachio,
              onTap: () => _openProduct(products[i]),
            ),
          ),
        ),
      ],
    );
  }

  // ── Category Products ──────────────────────────────────────────────────────
  Widget _buildCategoryProducts(ProductProvider provider) {
    final products = provider.categoryProducts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
          child: _SectionHeader(
            title: provider.categories.any((c) => c.id == _selectedCategoryId)
                ? provider.categories
                .firstWhere((c) => c.id == _selectedCategoryId)
                .name
                : 'Items',
            subtitle: '${products.length} items',
          ),
        ),
        products.isEmpty
            ? _buildProductShimmerGrid()
            : Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.68, // Taller grid items
            ),
            itemCount: products.length,
            itemBuilder: (_, i) => ProductCard(
              product: products[i],
              mode: ProductCardMode.grid,
              onTap: () => _openProduct(products[i]),
            ),
          ),
        ),
      ],
    );
  }

  // ── Search Results ─────────────────────────────────────────────────────────
  Widget _buildSearchResults(ProductProvider provider) {
    if (provider.isSearching) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(
            child: CircularProgressIndicator(color: AppColors.caramel)),
      );
    }

    final results = provider.searchResults;
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
        child: Column(
          children: [
            Text('No results found',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 8),
            Text('Try a different word or browse by category',
                textAlign: TextAlign.center,
                style: GoogleFonts.jost(
                    fontSize: 13, color: AppColors.mutedLight)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              '${results.length} result${results.length != 1 ? 's' : ''} for "${_searchTextCtrl.text}"',
              style:
              GoogleFonts.jost(fontSize: 13, color: AppColors.mutedLight),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.68,
            ),
            itemCount: results.length,
            itemBuilder: (_, i) => ProductCard(
              product: results[i],
              mode: ProductCardMode.grid,
              onTap: () => _openProduct(results[i]),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // ── Navigation helpers ─────────────────────────────────────────────────────
  void _openProduct(ProductModel product) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => ProductDetailScreen(product: product),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
                begin: const Offset(0, 0.04), end: Offset.zero)
                .animate(
                CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  Widget _buildProductShimmerRow() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(width: 14),
      itemBuilder: (_, __) => _shimmerBox(260, 170),
    );
  }

  Widget _buildProductShimmerGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.68,
        ),
        itemCount: 4,
        itemBuilder: (_, __) => _shimmerBox(240, double.infinity),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label, emoji;
  final String? imageUrl;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    required this.emoji,
    this.imageUrl,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 96,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.inkLight : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.inkLight.withValues(alpha: 0.25)
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: isSelected ? 10 : 6,
              offset: const Offset(0, 3),
            )
          ],
          border: Border.all(
            color: isSelected
                ? AppColors.inkLight
                : AppColors.borderLight.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 0.8,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.12)
                    : AppColors.bgLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.2)
                      : AppColors.borderLight,
                  width: 1,
                ),
              ),
              child: ClipOval(
                child: hasImage
                    ? CachedNetworkImage(
                  imageUrl: imageUrl!,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: isSelected
                            ? Colors.white
                            : AppColors.caramel,
                      ),
                    ),
                  ),
                  errorWidget: (_, __, ___) => _buildFallback(),
                )
                    : _buildFallback(),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.jost(
                  fontSize: 11,
                  fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.inkLight,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Center(
      child: Text(
        emoji.isEmpty ? '🍰' : emoji,
        style: TextStyle(
          fontSize: 26,
          color: isSelected ? Colors.white : null,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color? accentColor;

  const _SectionHeader(
      {required this.title, this.subtitle, this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (subtitle != null)
                Text(
                  subtitle!.toUpperCase(),
                  style: GoogleFonts.jost(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: accentColor ?? AppColors.caramel,
                    letterSpacing: 1.4,
                  ),
                ),
              if (subtitle != null) const SizedBox(height: 2),
              Text(
                title,
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 32,
          height: 1,
          color: (accentColor ?? AppColors.caramel).withValues(alpha: 0.4),
          margin: const EdgeInsets.only(bottom: 4),
        ),
      ],
    );
  }
}

class _AppBarBtn extends StatelessWidget {
  final IconData icon;
  final String? badge;
  final VoidCallback onTap;

  const _AppBarBtn({required this.icon, required this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceLight,
              border: Border.all(color: AppColors.borderLight, width: 0.8),
            ),
            child: Icon(icon, size: 19, color: AppColors.inkLight),
          ),
          if (badge != null)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.caramel,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  badge!,
                  style: GoogleFonts.jost(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GrainOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: 0.018,
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(
                  'https://www.transparenttextures.com/patterns/cream-paper.png'),
              repeat: ImageRepeat.repeat,
            ),
          ),
        ),
      ),
    );
  }
}

Widget _shimmerBox(double h, double w) => Container(
  height: h,
  width: w,
  decoration: BoxDecoration(
    color: AppColors.borderLight,
    borderRadius: BorderRadius.circular(18),
  ),
);
