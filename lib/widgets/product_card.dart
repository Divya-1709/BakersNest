// =============================================================================
// PRODUCT CARD — Reusable across Home, Search, Category, Wishlist screens
// Supports: horizontal scroll mode, grid mode, list mode
// Place at: lib/widgets/product_card.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/theme/app_colors.dart';
import '../models/product_model.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../providers/auth_provider.dart';

enum ProductCardMode {
  /// Fixed-width horizontal card (inside a horizontal ListView)
  horizontal,

  /// Fills parent width — used in GridView cells
  grid,

  /// Full-width row card — used in search / list views
  list,
}

class ProductCard extends StatefulWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final ProductCardMode mode;

  /// Badge text shown in top-right corner (e.g. 'New', 'Best Seller')
  final String? badge;
  final Color? badgeColor;

  /// Whether to show the quick-add-to-cart button
  final bool showAddToCart;

  /// Whether to show the favourite (heart) toggle
  final bool showFavourite;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.mode = ProductCardMode.grid,
    this.badge,
    this.badgeColor,
    this.showAddToCart = true,
    this.showFavourite = true,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _addCtrl;
  late Animation<double> _addScale;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _addCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _addScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 0.78)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 40),
      TweenSequenceItem(
          tween: Tween(begin: 0.78, end: 1.12)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 40),
      TweenSequenceItem(
          tween: Tween(begin: 1.12, end: 1.0)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 20),
    ]).animate(_addCtrl);
  }

  @override
  void dispose() {
    _addCtrl.dispose();
    super.dispose();
  }

  Future<void> _quickAdd(BuildContext context) async {
    if (_adding) return;
    
    final auth = context.read<AuthProvider>();
    if (auth.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to add items to cart')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _adding = true);
    _addCtrl.forward(from: 0);

    await context.read<CartProvider>().addToCart(
      userId: auth.user!.uid,
      product: widget.product,
      variant: widget.product.variants.isNotEmpty
          ? widget.product.variants.first
          : null,
      quantity: 1,
    );

    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _adding = false);
  }

  void _toggleFavourite(BuildContext context) {
    final auth = context.read<AuthProvider>();
    if (auth.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to favourite items')),
      );
      return;
    }

    final isFav = auth.user!.favouriteProductIds.contains(widget.product.id);

    HapticFeedback.selectionClick();
    context.read<ProductProvider>().toggleFavorite(
      userId: auth.user!.uid,
      productId: widget.product.id,
      isCurrentlyFavorite: isFav,
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.mode) {
      ProductCardMode.horizontal => _buildHorizontal(context),
      ProductCardMode.grid       => _buildGrid(context),
      ProductCardMode.list       => _buildList(context),
    };
  }

  // ── HORIZONTAL card ────────────────────────────────────────────────────────
  Widget _buildHorizontal(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 168,
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            SizedBox(
              height: 148,
              child: _imageStack(context, borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(17))),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: _cardInfo(context, compact: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── GRID card ──────────────────────────────────────────────────────────────
  Widget _buildGrid(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image — adjusted flex
            Expanded(
              flex: 46, // Reduced to give more room for text
              child: _imageStack(context, borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(17))),
            ),
            // Info
            Expanded(
              flex: 54, // Increased
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
                child: _cardInfo(context, compact: false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── LIST card ──────────────────────────────────────────────────────────────
  Widget _buildList(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        height: 100,
        decoration: _cardDecoration(),
        child: Row(
          children: [
            // Square thumbnail
            SizedBox(
              width: 100,
              child: _imageStack(
                context,
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(17)),
              ),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: _listInfo(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared image stack ─────────────────────────────────────────────────────
  Widget _imageStack(BuildContext context, {required BorderRadius borderRadius}) {
    final isFav = context
        .watch<AuthProvider>()
        .user
        ?.favouriteProductIds
        .contains(widget.product.id) ?? false;

    final inCart = context.watch<CartProvider>().isInCart(widget.product.id);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Image
        ClipRRect(
          borderRadius: borderRadius,
          child: widget.product.thumbnailUrl != null
              ? CachedNetworkImage(
            imageUrl: widget.product.thumbnailUrl!,
            fit: BoxFit.cover,
            placeholder: (context, url) => _imagePlaceholder(),
            errorWidget: (context, url, error) => _imagePlaceholder(),
          )
              : _imagePlaceholder(),
        ),

        // Dietary tags — top left
        Positioned(
          top: 8,
          left: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.product.isEggless) _DietTag(label: 'Egg-free'),
              if (widget.product.isVegan)   _DietTag(label: 'Vegan'),
              if (widget.product.isGlutenFree) _DietTag(label: 'GF'),
            ],
          ),
        ),

        // Video Badge — top left (below diet tags if any)
        if (widget.product.videoUrls.isNotEmpty)
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 12),
            ),
          ),

        // Badge — top right
        if (widget.badge != null)
          Positioned(
            top: 8,
            right: widget.showFavourite ? 36 : 8,
            child: _Badge(
              label: widget.badge!,
              color: widget.badgeColor ?? AppColors.caramel,
            ),
          ),

        // Favourite button — top right corner
        if (widget.showFavourite)
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => _toggleFavourite(context),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 14,
                  color: isFav ? AppColors.rose : AppColors.mutedLight,
                ),
              ),
            ),
          ),

        // Discount badge — bottom right
        if (widget.product.hasDiscount)
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${widget.product.discountPercent.toInt()}% off',
                style: GoogleFonts.jost(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),

        // In-cart indicator — bottom left
        if (inCart)
          Positioned(
            bottom: 8,
            left: widget.product.videoUrls.isNotEmpty ? 32 : 8,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.pistachio,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_rounded,
                      size: 9, color: Colors.white),
                  const SizedBox(width: 3),
                  Text(
                    'In Cart',
                    style: GoogleFonts.jost(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ── Grid / Horizontal info section ────────────────────────────────────────
  Widget _cardInfo(BuildContext context, {required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name
        Text(
          widget.product.name,
          maxLines: compact ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cormorantGaramond(
            fontSize: compact ? 14 : 15,
            fontWeight: FontWeight.w700,
            color: AppColors.inkLight,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 2),
        // Category
        Text(
          widget.product.categoryName,
          style: GoogleFonts.jost(
            fontSize: 10,
            color: AppColors.mutedLight,
          ),
        ),
        
        // Flexible space
        const Spacer(),

        // Price + rating row + quick-add
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Price column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '₹${widget.product.displayPrice.toInt()}',
                    style: GoogleFonts.jost(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.caramel,
                    ),
                  ),
                  if (widget.product.hasDiscount)
                    Text(
                      '₹${widget.product.basePrice.toInt()}',
                      style: GoogleFonts.jost(
                        fontSize: 9,
                        color: AppColors.mutedLight,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ),

            // Rating
            if (widget.product.averageRating > 0) ...[
              const Icon(Icons.star_rounded,
                  size: 11, color: AppColors.warning),
              const SizedBox(width: 2),
              Text(
                widget.product.averageRating.toStringAsFixed(1),
                style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink2Light,
                ),
              ),
              const SizedBox(width: 4),
            ],

            // Quick-add button
            if (widget.showAddToCart && widget.product.isAvailable)
              _QuickAddButton(
                ctrl: _addCtrl,
                scale: _addScale,
                adding: _adding,
                onTap: () => _quickAdd(context),
              ),
          ],
        ),
      ],
    );
  }

  // ── List info section ──────────────────────────────────────────────────────
  Widget _listInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          widget.product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cormorantGaramond(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.inkLight,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.product.categoryName,
          style: GoogleFonts.jost(fontSize: 10, color: AppColors.mutedLight),
        ),
        const Spacer(),
        Row(
          children: [
            Text(
              '₹${widget.product.displayPrice.toInt()}',
              style: GoogleFonts.jost(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.caramel,
              ),
            ),
            if (widget.product.hasDiscount) ...[
              const SizedBox(width: 6),
              Text(
                '₹${widget.product.basePrice.toInt()}',
                style: GoogleFonts.jost(
                  fontSize: 10,
                  color: AppColors.mutedLight,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
            const Spacer(),
            if (widget.product.averageRating > 0) ...[
              const Icon(Icons.star_rounded,
                  size: 11, color: AppColors.warning),
              const SizedBox(width: 2),
              Text(
                widget.product.averageRating.toStringAsFixed(1),
                style: GoogleFonts.jost(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2Light),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderLight, width: 0.8),
      boxShadow: [
        BoxShadow(
          color: AppColors.inkLight.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.surfaceAltLight,
      child: Center(
        child: Text(
          widget.product.name.isNotEmpty ? widget.product.name[0] : 'B',
          style: GoogleFonts.cormorantGaramond(
            fontSize: 38,
            fontWeight: FontWeight.w700,
            color: AppColors.caramelLight,
          ),
        ),
      ),
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  final AnimationController ctrl;
  final Animation<double> scale;
  final bool adding;
  final VoidCallback onTap;

  const _QuickAddButton({
    required this.ctrl,
    required this.scale,
    required this.adding,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: adding ? null : onTap,
      child: AnimatedBuilder(
        animation: scale,
        builder: (context, child) => Transform.scale(
          scale: scale.value,
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: adding ? AppColors.pistachio : AppColors.caramel,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            adding ? Icons.check_rounded : Icons.add_rounded,
            size: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _DietTag extends StatelessWidget {
  final String label;
  const _DietTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.pistachioLight,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontSize: 8,
          fontWeight: FontWeight.w600,
          color: AppColors.pistachioDark,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class ProductCardShimmer extends StatefulWidget {
  final ProductCardMode mode;
  const ProductCardShimmer({super.key, this.mode = ProductCardMode.grid});

  @override
  State<ProductCardShimmer> createState() => _ProductCardShimmerState();
}

class _ProductCardShimmerState extends State<ProductCardShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final base = Color.lerp(
          AppColors.borderLight,
          AppColors.surfaceAltLight,
          _anim.value,
        )!;

        if (widget.mode == ProductCardMode.list) {
          return Container(
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight, width: 0.8),
            ),
            child: Row(
              children: [
                Container(
                  width: 100,
                  decoration: BoxDecoration(
                    color: base,
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(17)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _shimmerLine(base, 0.7),
                        const SizedBox(height: 8),
                        _shimmerLine(base, 0.4),
                        const SizedBox(height: 12),
                        _shimmerLine(base, 0.3),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: Column(
            children: [
              Expanded(
                flex: 58,
                child: Container(
                  decoration: BoxDecoration(
                    color: base,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(17)),
                  ),
                ),
              ),
              Expanded(
                flex: 42,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _shimmerLine(base, 0.8),
                      const SizedBox(height: 6),
                      _shimmerLine(base, 0.5),
                      const Spacer(),
                      _shimmerLine(base, 0.4),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _shimmerLine(Color color, double widthFactor) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }
}
