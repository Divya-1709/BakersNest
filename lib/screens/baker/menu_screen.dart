// =============================================================================
// BAKER MENU SCREEN
// Lists categories — tap to view products in that category
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';
import '../../providers/product_provider.dart';
import 'add_edit_item_screen.dart';
import 'category_screen.dart';

class BakerMenuScreen extends StatefulWidget {
  const BakerMenuScreen({super.key});

  @override
  State<BakerMenuScreen> createState() => _BakerMenuScreenState();
}

class _BakerMenuScreenState extends State<BakerMenuScreen> {
  String? _selectedCategoryId;
  String _filter = 'all'; // 'all', 'active', 'outOfStock', 'hidden'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ProductProvider>();
      provider.initBakerProducts();
      provider.initHomeData();
    });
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
            if (_selectedCategoryId != null) _buildFilterChips(),
            Expanded(child: _selectedCategoryId == null ? _buildCategoryGrid() : _buildProductList()),
          ],
        ),
        floatingActionButton: _buildFab(),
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
        bottom: 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgLight,
        border: Border(
            bottom: BorderSide(color: AppColors.borderLight, width: 0.8)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (_selectedCategoryId != null) {
                setState(() => _selectedCategoryId = null);
              } else {
                Navigator.pop(context);
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border:
                Border.all(color: AppColors.borderLight, width: 0.8),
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
                Text(_selectedCategoryId == null ? 'Categories' : 'My Menu',
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight)),
                Consumer<ProductProvider>(
                  builder: (_, p, __) {
                    if (_selectedCategoryId == null) {
                      return Text('${p.categories.length} categories',
                          style: GoogleFonts.jost(fontSize: 12, color: AppColors.mutedLight));
                    }
                    final products = _filteredProducts(p.allProducts);
                    return Text('${products.length} items',
                        style: GoogleFonts.jost(fontSize: 12, color: AppColors.mutedLight));
                  },
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoryScreen())),
            child: Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight, width: 0.8),
              ),
              child: const Icon(Icons.category_outlined,
                  color: AppColors.caramel, size: 18),
            ),
          ),
          GestureDetector(
            onTap: _openAddScreen,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.caramel,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded,
                  color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Category Grid ─────────────────────────────────────────────────────────
  Widget _buildCategoryGrid() {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        if (provider.categories.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppColors.caramel));
        }

        return GridView.builder(
          padding: const EdgeInsets.all(20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemCount: provider.categories.length,
          itemBuilder: (context, i) {
            final cat = provider.categories[i];
            return GestureDetector(
              onTap: () => setState(() => _selectedCategoryId = cat.id),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderLight, width: 0.8),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 60, height: 60,
                      decoration: const BoxDecoration(color: AppColors.surfaceAltLight, shape: BoxShape.circle),
                      child: ClipOval(
                        child: (cat.imageUrl?.isNotEmpty ?? false)
                            ? CachedNetworkImage(imageUrl: cat.imageUrl!, fit: BoxFit.cover)
                            : Center(child: Text(cat.iconEmoji, style: const TextStyle(fontSize: 28))),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(cat.name,
                        style: GoogleFonts.jost(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.inkLight)),
                    Text('${provider.allProducts.where((p) => p.categoryId == cat.id).length} items',
                        style: GoogleFonts.jost(fontSize: 11, color: AppColors.mutedLight)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── Filter Chips ───────────────────────────────────────────────────────────
  Widget _buildFilterChips() {
    final filters = [
      ('all', 'All'),
      ('active', 'Active'),
      ('outOfStock', 'Out of Stock'),
      ('hidden', 'Hidden'),
    ];

    return Container(
      color: AppColors.bgLight,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final selected = _filter == f.$1;
            return GestureDetector(
              onTap: () => setState(() => _filter = f.$1),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.caramel : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.caramel
                        : AppColors.borderLight,
                    width: 0.8,
                  ),
                ),
                child: Text(
                  f.$2,
                  style: GoogleFonts.jost(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color:
                    selected ? Colors.white : AppColors.mutedLight,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Product List ───────────────────────────────────────────────────────────
  Widget _buildProductList() {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
              child: CircularProgressIndicator(
                  color: AppColors.caramel, strokeWidth: 2));
        }

        final products = _filteredProducts(provider.allProducts);

        if (products.isEmpty) {
          return _EmptyState(filter: _filter, onAdd: _openAddScreen);
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: products.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _ProductTile(
            product: products[i],
            onTap: () => _openEditScreen(products[i]),
            onToggle: (isAvailable) {
              provider.toggleProductAvailability(
                productId: products[i].id,
                isAvailable: isAvailable,
              );
            },
            onDelete: () => _deleteProduct(products[i]),
          ),
        );
      },
    );
  }

  List<ProductModel> _filteredProducts(List<ProductModel> all) {
    List<ProductModel> filtered = all.where((p) => p.categoryId == _selectedCategoryId).toList();
    
    switch (_filter) {
      case 'active':
        return filtered.where((p) => p.status == ProductStatus.active).toList();
      case 'outOfStock':
        return filtered
            .where((p) => p.status == ProductStatus.outOfStock)
            .toList();
      case 'hidden':
        return filtered.where((p) => p.status == ProductStatus.hidden).toList();
      default:
        // 'all' filter: includes active, outOfStock, hidden
        return filtered;
    }
  }

  // ── FAB ────────────────────────────────────────────────────────────────────
  Widget _buildFab() {
    return FloatingActionButton.extended(
      onPressed: _openAddScreen,
      backgroundColor: AppColors.caramel,
      elevation: 2,
      label: Text('Add Item',
          style: GoogleFonts.jost(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white)),
      icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
    );
  }

  // ── Navigation ─────────────────────────────────────────────────────────────
  void _openAddScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => const AddEditItemScreen(product: null)),
    );
  }

  void _openEditScreen(ProductModel product) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => AddEditItemScreen(product: product)),
    );
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _QuickDeleteDialog(name: product.name),
    );
    if (confirmed == true && mounted) {
      await context.read<ProductProvider>().deleteProduct(product.id);
    }
  }
}

// =============================================================================
// PRODUCT TILE
// =============================================================================

class _ProductTile extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _ProductTile({
    required this.product,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = product.status == ProductStatus.active;
    final isOutOfStock = product.status == ProductStatus.outOfStock;
    final statusColor = _statusColor(product.status);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(10),
                border:
                Border.all(color: AppColors.borderLight, width: 0.5),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  product.thumbnailUrl != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(product.thumbnailUrl!,
                        fit: BoxFit.cover),
                  )
                      : const Center(
                    child: Icon(Icons.bakery_dining_outlined,
                        size: 24, color: AppColors.mutedLight),
                  ),
                  if (product.videoUrls.isNotEmpty)
                    const Positioned(
                      bottom: 2,
                      right: 2,
                      child: Icon(Icons.videocam, size: 12, color: Colors.white),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusLabel(product.status),
                          style: GoogleFonts.jost(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.categoryName,
                    style: GoogleFonts.jost(
                        fontSize: 11, color: AppColors.mutedLight),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '₹${product.displayPrice.toInt()}',
                              style: GoogleFonts.jost(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.caramel,
                              ),
                            ),
                            if (product.variants.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '· ${product.variants.length} variants',
                                  style: GoogleFonts.jost(
                                      fontSize: 11,
                                      color: AppColors.mutedLight),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (product.isBestSeller)
                        _Badge('Best Seller', AppColors.caramel),
                      if (product.isNewArrival)
                        _Badge('New', AppColors.pistachio),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            Column(
              children: [
                Switch(
                  value: isActive,
                  onChanged: onToggle,
                  activeColor: AppColors.pistachio,
                  activeTrackColor:
                  AppColors.pistachio.withValues(alpha: 0.25),
                  inactiveThumbColor: isOutOfStock ? AppColors.warning : AppColors.mutedLight,
                  inactiveTrackColor: isOutOfStock ? AppColors.warning.withValues(alpha: 0.2) : AppColors.borderLight,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                GestureDetector(
                  onTap: onTap,
                  child: const Icon(Icons.edit_outlined,
                      size: 16, color: AppColors.mutedLight),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(ProductStatus s) {
    switch (s) {
      case ProductStatus.active:
        return AppColors.success;
      case ProductStatus.outOfStock:
        return AppColors.warning;
      case ProductStatus.hidden:
        return AppColors.mutedLight;
      default:
        return AppColors.error;
    }
  }

  String _statusLabel(ProductStatus s) {
    switch (s) {
      case ProductStatus.active:
        return 'Active';
      case ProductStatus.outOfStock:
        return 'Out of Stock';
      case ProductStatus.hidden:
        return 'Hidden';
      default:
        return 'Discontinued';
    }
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: color),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String filter;
  final VoidCallback onAdd;

  const _EmptyState({required this.filter, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final isFiltered = filter != 'all';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Icon(Icons.bakery_dining_outlined,
                  size: 28, color: AppColors.mutedLight),
            ),
            const SizedBox(height: 16),
            Text(
              isFiltered ? 'No items here' : 'Your menu is empty',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight),
            ),
            const SizedBox(height: 6),
            Text(
              isFiltered
                  ? 'No items match this filter'
                  : 'Add your first baked item to get started',
              textAlign: TextAlign.center,
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight),
            ),
            if (!isFiltered) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onAdd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.caramel,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 13),
                ),
                child: Text('Add First Item',
                    style: GoogleFonts.jost(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickDeleteDialog extends StatelessWidget {
  final String name;
  const _QuickDeleteDialog({required this.name});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceLight,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Delete "$name"?',
                textAlign: TextAlign.center,
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 8),
            Text('This cannot be undone.',
                style: GoogleFonts.jost(
                    fontSize: 13, color: AppColors.mutedLight)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppColors.borderLight, width: 0.8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('Cancel',
                        style: GoogleFonts.jost(
                            fontSize: 13, color: AppColors.inkLight)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('Delete',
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
}
