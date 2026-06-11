// =============================================================================
// PRODUCT DETAIL SCREEN
// Full product view: image gallery, variants, addons, custom message,
// add to cart — luxury editorial feel
// Place at: lib/screens/customer/product_detail_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../models/product_model.dart';
import '../../models/cart_item_model.dart';
import '../../widgets/product_video_player.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  int _selectedMediaIndex = 0;
  ProductVariant? _selectedVariant;
  final Set<String> _selectedAddonIds = {};
  String _cakeMessage = '';
  String? _selectedFlavour;
  int _quantity = 1;
  bool _isAddingToCart = false;
  final TextEditingController _messageCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fade =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);

    // Pre-select first available variant
    final available =
    widget.product.variants.where((v) => v.isAvailable).toList();
    if (available.isNotEmpty) _selectedVariant = available.first;

    // Pre-select first flavour
    if (widget.product.availableFlavours.isNotEmpty) {
      _selectedFlavour = widget.product.availableFlavours.first;
    }

    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  double get _effectivePrice {
    if (_selectedVariant != null) return _selectedVariant!.effectivePrice;
    return widget.product.displayPrice;
  }

  double get _addonTotal {
    return widget.product.addons
        .where((a) => _selectedAddonIds.contains(a.id))
        .fold(0.0, (sum, a) => sum + a.price);
  }

  double get _lineTotal => (_effectivePrice + _addonTotal) * _quantity;

  Future<void> _addToCart() async {
    final auth = context.read<AuthProvider>();
    if (auth.user == null) {
      _showSnack('Please log in to add items to cart');
      return;
    }

    // Validate required addons
    final requiredAddons =
    widget.product.addons.where((a) => a.isRequired).toList();
    for (final addon in requiredAddons) {
      if (!_selectedAddonIds.contains(addon.id)) {
        _showSnack('Please select: ${addon.name}');
        return;
      }
    }

    setState(() => _isAddingToCart = true);

    final selectedAddons = widget.product.addons
        .where((a) => _selectedAddonIds.contains(a.id))
        .map((a) => CartItemAddon(
      addonId: a.id,
      addonName: a.name,
      price: a.price,
    ))
        .toList();

    await context.read<CartProvider>().addToCart(
      userId: auth.user!.uid,
      product: widget.product,
      variant: _selectedVariant,
      addons: selectedAddons,
      customMessage: _cakeMessage.isEmpty ? null : _cakeMessage,
      chosenFlavour: _selectedFlavour,
      quantity: _quantity,
    );

    setState(() => _isAddingToCart = false);

    if (mounted) {
      _showAddedSheet();
    }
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

  void _showAddedSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.pistachioLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: AppColors.pistachioDark, size: 24),
            ),
            const SizedBox(height: 14),
            Text('Added to Cart',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 4),
            Text(
              '${widget.product.name} · ${_quantity}x · ₹${_lineTotal.toInt()}',
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppColors.borderLight, width: 0.8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding:
                      const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text('Keep Browsing',
                        style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkLight)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const CartScreen()));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.caramel,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                      padding:
                      const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text('View Cart',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: FadeTransition(
          opacity: _fade,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildImageSliver(product),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopInfo(product),
                      if (product.variants.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildVariantsSection(product),
                      ],
                      if (product.availableFlavours.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildFlavoursSection(product),
                      ],
                      if (product.addons.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildAddonsSection(product),
                      ],
                      if (product.allowCustomMessage) ...[
                        const SizedBox(height: 24),
                        _buildCustomMessageSection(product),
                      ],
                      const SizedBox(height: 24),
                      _buildQuantitySection(),
                      const SizedBox(height: 24),
                      _buildPrepTimeCard(product),
                      if (product.isEggless ||
                          product.isVegan ||
                          product.isGlutenFree) ...[
                        const SizedBox(height: 24),
                        _buildDietarySection(product),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildAddToCartBar(),
      ),
    );
  }

  // ── Image Sliver ───────────────────────────────────────────────────────────
  SliverAppBar _buildImageSliver(ProductModel product) {
    final mediaList = [...product.imageUrls, ...product.videoUrls];
    
    return SliverAppBar(
      backgroundColor: AppColors.surfaceAltLight,
      expandedHeight: 320,
      pinned: true,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8)
              ],
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 15, color: AppColors.inkLight),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
          child: Consumer<CartProvider>(
            builder: (_, cart, __) => GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CartScreen())),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8)
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shopping_bag_outlined,
                        size: 15, color: AppColors.caramel),
                    if (cart.itemCount > 0) ...[
                      const SizedBox(width: 5),
                      Text(
                        '${cart.itemCount}',
                        style: GoogleFonts.jost(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.caramel),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          children: [
            // Media list
            PageView.builder(
              itemCount: mediaList.isNotEmpty ? mediaList.length : 1,
              onPageChanged: (i) =>
                  setState(() => _selectedMediaIndex = i),
              itemBuilder: (_, i) {
                if (mediaList.isEmpty) return _imagePlaceholder(product);
                
                final url = mediaList[i];
                final isVideo = i >= product.imageUrls.length;

                if (isVideo) {
                  return ProductVideoPlayer(videoUrl: url);
                }

                return CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => _imagePlaceholder(product),
                  errorWidget: (_, __, ___) =>
                      _imagePlaceholder(product),
                );
              },
            ),
            // Page dots
            if (mediaList.length > 1)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: mediaList
                      .asMap()
                      .entries
                      .map((e) => AnimatedContainer(
                    duration:
                    const Duration(milliseconds: 200),
                    margin:
                    const EdgeInsets.symmetric(horizontal: 3),
                    width: _selectedMediaIndex == e.key ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _selectedMediaIndex == e.key
                          ? AppColors.caramel
                          : Colors.white
                          .withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ))
                      .toList(),
                ),
              ),
            // Video indicator overlay
            if (_selectedMediaIndex >= product.imageUrls.length && mediaList.isNotEmpty)
              Positioned(
                top: 80,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.videocam, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text('VIDEO', style: GoogleFonts.jost(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            // Gradient fade bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 60,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.bgLight.withValues(alpha: 0.6),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Top Info ───────────────────────────────────────────────────────────────
  Widget _buildTopInfo(ProductModel product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category + badges row
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(8),
                border:
                Border.all(color: AppColors.borderLight, width: 0.5),
              ),
              child: Text(
                product.categoryName,
                style: GoogleFonts.jost(
                    fontSize: 11,
                    color: AppColors.mutedLight,
                    letterSpacing: 0.2),
              ),
            ),
            if (product.isBestSeller) ...[
              const SizedBox(width: 8),
              _SmallBadge('Best Seller', AppColors.rose),
            ],
            if (product.isNewArrival) ...[
              const SizedBox(width: 8),
              _SmallBadge('New', AppColors.pistachio),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          product.name,
          style: GoogleFonts.cormorantGaramond(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.inkLight,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.description,
          style: GoogleFonts.jost(
            fontSize: 13,
            color: AppColors.ink2Light,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Starting from',
                  style: GoogleFonts.jost(
                      fontSize: 10, color: AppColors.mutedLight),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${product.displayPrice.toInt()}',
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.caramel,
                        height: 1.0,
                      ),
                    ),
                    if (product.hasDiscount) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '₹${product.basePrice.toInt()}',
                          style: GoogleFonts.jost(
                            fontSize: 14,
                            color: AppColors.mutedLight,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const Spacer(),
            // Rating
            if (product.averageRating > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3),
                      width: 0.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 15, color: AppColors.warning),
                    const SizedBox(width: 4),
                    Text(
                      product.averageRating.toStringAsFixed(1),
                      style: GoogleFonts.jost(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkLight),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(${product.reviewCount})',
                      style: GoogleFonts.jost(
                          fontSize: 11, color: AppColors.mutedLight),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  // ── Variants ───────────────────────────────────────────────────────────────
  Widget _buildVariantsSection(ProductModel product) {
    return _DetailSection(
      title: 'Choose Size',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: product.variants.map((v) {
          final isSelected = _selectedVariant?.id == v.id;
          final isAvailable = v.isAvailable;
          return GestureDetector(
            onTap: isAvailable
                ? () => setState(() => _selectedVariant = v)
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.inkLight
                    : isAvailable
                    ? AppColors.surfaceLight
                    : AppColors.borderLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.inkLight
                      : AppColors.borderLight,
                  width: isSelected ? 1.5 : 0.8,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    v.label,
                    style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : isAvailable
                          ? AppColors.inkLight
                          : AppColors.mutedLight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '₹${v.effectivePrice.toInt()}',
                    style: GoogleFonts.jost(
                      fontSize: 11,
                      color: isSelected
                          ? AppColors.caramelLight
                          : AppColors.caramel,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (!isAvailable)
                    Text('Out of stock',
                        style: GoogleFonts.jost(
                            fontSize: 9, color: AppColors.mutedLight)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Flavours ───────────────────────────────────────────────────────────────
  Widget _buildFlavoursSection(ProductModel product) {
    return _DetailSection(
      title: 'Choose Flavour',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: product.availableFlavours.map((f) {
          final isSelected = _selectedFlavour == f;
          return GestureDetector(
            onTap: () => setState(() => _selectedFlavour = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.roseLight
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.rose : AppColors.borderLight,
                  width: isSelected ? 1.5 : 0.8,
                ),
              ),
              child: Text(
                f,
                style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.w400,
                  color:
                  isSelected ? AppColors.roseDark : AppColors.inkLight,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Addons ─────────────────────────────────────────────────────────────────
  Widget _buildAddonsSection(ProductModel product) {
    return _DetailSection(
      title: 'Add-ons',
      child: Column(
        children: product.addons.asMap().entries.map((e) {
          final i = e.key;
          final addon = e.value;
          final isSelected = _selectedAddonIds.contains(addon.id);
          final isLast = i == product.addons.length - 1;

          return Column(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      if (!addon.isRequired)
                        _selectedAddonIds.remove(addon.id);
                    } else {
                      _selectedAddonIds.add(addon.id);
                    }
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.caramel
                              : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.caramel
                                : AppColors.borderLight,
                            width: isSelected ? 1.5 : 0.8,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check_rounded,
                            size: 13, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  addon.name,
                                  style: GoogleFonts.jost(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.inkLight,
                                  ),
                                ),
                                if (addon.isRequired) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.roseLight,
                                      borderRadius:
                                      BorderRadius.circular(4),
                                    ),
                                    child: Text('Required',
                                        style: GoogleFonts.jost(
                                            fontSize: 9,
                                            color: AppColors.roseDark)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      Text(
                        addon.price > 0
                            ? '+₹${addon.price.toInt()}'
                            : 'Free',
                        style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: addon.price > 0
                              ? AppColors.caramel
                              : AppColors.pistachio,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Container(height: 0.5, color: AppColors.borderLight),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Custom Message ─────────────────────────────────────────────────────────
  Widget _buildCustomMessageSection(ProductModel product) {
    return _DetailSection(
      title: 'Cake Message',
      subtitle: 'Optional — write on the cake',
      child: TextField(
        controller: _messageCtrl,
        maxLength: product.maxCustomMessageLength,
        style: GoogleFonts.jost(fontSize: 14, color: AppColors.inkLight),
        onChanged: (v) => _cakeMessage = v,
        decoration: InputDecoration(
          hintText:
          'e.g. Happy Birthday Priya! ❤️',
          hintStyle: GoogleFonts.jost(
              fontSize: 13, color: AppColors.hintLight),
          filled: true,
          fillColor: AppColors.surfaceLight,
          contentPadding: const EdgeInsets.all(14),
          counterStyle: GoogleFonts.jost(
              fontSize: 10, color: AppColors.mutedLight),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: AppColors.borderLight, width: 0.8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: AppColors.borderLight, width: 0.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: AppColors.caramel, width: 1.5),
          ),
        ),
      ),
    );
  }

  // ── Quantity ───────────────────────────────────────────────────────────────
  Widget _buildQuantitySection() {
    return Row(
      children: [
        Text('Quantity',
            style: GoogleFonts.cormorantGaramond(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight)),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: Row(
            children: [
              _QtyBtn(
                icon: Icons.remove_rounded,
                onTap: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
              ),
              SizedBox(
                width: 44,
                child: Center(
                  child: Text(
                    '$_quantity',
                    style: GoogleFonts.jost(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight),
                  ),
                ),
              ),
              _QtyBtn(
                icon: Icons.add_rounded,
                onTap: _quantity <
                    (widget.product.maxOrdersPerDay ?? 99)
                    ? () => setState(() => _quantity++)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Prep Time Card ─────────────────────────────────────────────────────────
  Widget _buildPrepTimeCard(ProductModel product) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.schedule_rounded,
                size: 18, color: AppColors.warning),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preparation Time',
                  style: GoogleFonts.jost(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkLight),
                ),
                Text(
                  'Ready in ${product.preparationTimeHours} hours · '
                      '${product.requiresPreOrder ? 'Pre-order required ${product.preOrderHoursRequired}h ahead' : 'Same day available'}',
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Dietary Section ────────────────────────────────────────────────────────
  Widget _buildDietarySection(ProductModel product) {
    final tags = <(String, Color, Color)>[];
    if (product.isEggless) {
      tags.add(('Egg-free', AppColors.pistachioLight, AppColors.pistachioDark));
    }
    if (product.isVegan) {
      tags.add(('Vegan', AppColors.pistachioLight, AppColors.pistachioDark));
    }
    if (product.isGlutenFree) {
      tags.add(('Gluten-free', AppColors.warningBg, AppColors.warning));
    }
    if (product.containsNuts) {
      tags.add(('Contains Nuts', AppColors.errorBg, AppColors.error));
    }

    return _DetailSection(
      title: 'Dietary Info',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: tags
            .map((t) => Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: t.$2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: t.$3.withValues(alpha: 0.3), width: 0.5),
          ),
          child: Text(t.$1,
              style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: t.$3)),
        ))
            .toList(),
      ),
    );
  }

  // ── Add To Cart Bar ────────────────────────────────────────────────────────
  Widget _buildAddToCartBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          22, 14, 22, MediaQuery.of(context).padding.bottom + 14),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        border:
        Border(top: BorderSide(color: AppColors.borderLight, width: 0.5)),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total',
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight)),
              Text(
                '₹${_lineTotal.toInt()}',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.caramel,
                    height: 1.0),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed:
                (widget.product.isAvailable && !_isAddingToCart)
                    ? _addToCart
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.caramel,
                  disabledBackgroundColor: AppColors.borderLight,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _isAddingToCart
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : Text(
                  widget.product.isAvailable
                      ? 'Add to Cart'
                      : 'Out of Stock',
                  style: GoogleFonts.jost(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(ProductModel product) {
    return Container(
      color: AppColors.surfaceAltLight,
      child: Center(
        child: Text(
          product.name.isNotEmpty ? product.name[0] : 'B',
          style: GoogleFonts.cormorantGaramond(
            fontSize: 80,
            fontWeight: FontWeight.w700,
            color: AppColors.caramelLight,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _DetailSection extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const _DetailSection(
      {required this.title, required this.child, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title,
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            if (subtitle != null) ...[
              const SizedBox(width: 8),
              Text(subtitle!,
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _SmallBadge(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.5),
      ),
      child: Text(label,
          style: GoogleFonts.jost(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color == AppColors.rose
                  ? AppColors.roseDark
                  : AppColors.pistachioDark)),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _QtyBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon,
            size: 18,
            color: onTap != null
                ? AppColors.caramel
                : AppColors.hintLight),
      ),
    );
  }
}