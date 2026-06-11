// =============================================================================
// ADD / EDIT ITEM SCREEN
// Route: Navigator.push(context, MaterialPageRoute(
//   builder: (_) => AddEditItemScreen(product: existingProduct))) // null = add
// =============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';
import '../../providers/product_provider.dart';

class AddEditItemScreen extends StatefulWidget {
  final ProductModel? product; // null = Add mode, non-null = Edit mode
  const AddEditItemScreen({super.key, this.product});

  @override
  State<AddEditItemScreen> createState() => _AddEditItemScreenState();
}

class _AddEditItemScreenState extends State<AddEditItemScreen> {
  final _formKey = GlobalKey<FormState>();
  bool get _isEditing => widget.product != null;

  // ── Controllers ────────────────────────────────────────────────────────────
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _basePriceCtrl;
  late TextEditingController _discountPriceCtrl;
  late TextEditingController _prepTimeCtrl;
  late TextEditingController _maxOrdersCtrl;

  // ── State ──────────────────────────────────────────────────────────────────
  String? _selectedCategoryId;
  String _selectedCategoryName = '';
  ProductStatus _status = ProductStatus.active;
  List<ProductVariant> _variants = [];
  bool _isEggless = false;
  bool _isVegan = false;
  bool _isGlutenFree = false;
  bool _containsNuts = false;
  bool _containsDairy = true;
  bool _allowCustomMessage = false;
  bool _isFeatured = false;
  bool _isNewArrival = false;
  bool _isBestSeller = false;
  bool _requiresPreOrder = false;
  bool _isSaving = false;

  final List<String> _imagePaths = [];
  String? _videoPath;

  // Variant being edited inline
  final _variantLabelCtrl = TextEditingController();
  final _variantPriceCtrl = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _basePriceCtrl =
        TextEditingController(text: p?.basePrice.toStringAsFixed(0) ?? '');
    _discountPriceCtrl = TextEditingController(
        text: p?.discountedPrice?.toStringAsFixed(0) ?? '');
    _prepTimeCtrl = TextEditingController(
        text: p?.preparationTimeHours.toString() ?? '24');
    _maxOrdersCtrl = TextEditingController(
        text: p?.maxOrdersPerDay?.toString() ?? '');

    if (p != null) {
      _selectedCategoryId = p.categoryId;
      _selectedCategoryName = p.categoryName;
      _status = p.status;
      _variants = List.from(p.variants);
      _isEggless = p.isEggless;
      _isVegan = p.isVegan;
      _isGlutenFree = p.isGlutenFree;
      _containsNuts = p.containsNuts;
      _containsDairy = p.containsDairy;
      _allowCustomMessage = p.allowCustomMessage;
      _isFeatured = p.isFeatured;
      _isNewArrival = p.isNewArrival;
      _isBestSeller = p.isBestSeller;
      _requiresPreOrder = p.requiresPreOrder;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _basePriceCtrl.dispose();
    _discountPriceCtrl.dispose();
    _prepTimeCtrl.dispose();
    _maxOrdersCtrl.dispose();
    _variantLabelCtrl.dispose();
    _variantPriceCtrl.dispose();
    super.dispose();
  }

  // ── Media Picking ─────────────────────────────────────────────────────────
  Future<void> _pickImage() async {
    if (_imagePaths.length >= 3) {
      _showSnack('Maximum 3 images allowed', isError: true);
      return;
    }
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _imagePaths.add(image.path));
    }
  }

  void _removeImage(int index) => setState(() => _imagePaths.removeAt(index));

  Future<void> _pickVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      setState(() => _videoPath = video.path);
    }
  }

  // ── Save ───────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      _showSnack('Please select a category', isError: true);
      return;
    }

    if (!_isEditing && _imagePaths.isEmpty) {
      _showSnack('Please select at least one image', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final now = DateTime.now();
    final product = ProductModel(
      id: widget.product?.id ?? '',
      name: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      categoryId: _selectedCategoryId!,
      categoryName: _selectedCategoryName,
      imageUrls: widget.product?.imageUrls ?? [],
      videoUrls: widget.product?.videoUrls ?? [],
      status: _status,
      basePrice: double.tryParse(_basePriceCtrl.text) ?? 0,
      discountedPrice: _discountPriceCtrl.text.isNotEmpty
          ? double.tryParse(_discountPriceCtrl.text)
          : null,
      variants: _variants,
      allowCustomMessage: _allowCustomMessage,
      isEggless: _isEggless,
      isVegan: _isVegan,
      isGlutenFree: _isGlutenFree,
      containsNuts: _containsNuts,
      containsDairy: _containsDairy,
      preparationTimeHours: int.tryParse(_prepTimeCtrl.text) ?? 24,
      maxOrdersPerDay: _maxOrdersCtrl.text.isNotEmpty
          ? int.tryParse(_maxOrdersCtrl.text)
          : null,
      requiresPreOrder: _requiresPreOrder,
      isFeatured: _isFeatured,
      isNewArrival: _isNewArrival,
      isBestSeller: _isBestSeller,
      averageRating: widget.product?.averageRating ?? 0,
      reviewCount: widget.product?.reviewCount ?? 0,
      createdAt: widget.product?.createdAt ?? now,
      updatedAt: now,
    );

    final provider = context.read<ProductProvider>();
    bool success;
    if (_isEditing) {
      success = await provider.updateProduct(product, 
          newImagePaths: _imagePaths.isNotEmpty ? _imagePaths : null, newVideoPath: _videoPath);
    } else {
      success = await provider.addProduct(product, 
          imagePaths: _imagePaths, videoPath: _videoPath);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      _showSnack(_isEditing ? 'Item updated' : 'Item added');
      Navigator.pop(context, true);
    } else {
      _showSnack(provider.errorMessage ?? 'Failed to save', isError: true);
    }
  }

  // ── Delete ─────────────────────────────────────────────────────────────────
  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _DeleteDialog(name: widget.product!.name),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    final success =
    await context.read<ProductProvider>().deleteProduct(widget.product!.id);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      _showSnack('Item deleted');
      Navigator.pop(context, true);
    } else {
      _showSnack('Failed to delete', isError: true);
    }
  }

  // ── Add variant inline ─────────────────────────────────────────────────────
  void _addVariant() {
    final label = _variantLabelCtrl.text.trim();
    final price = double.tryParse(_variantPriceCtrl.text.trim());
    if (label.isEmpty || price == null) {
      _showSnack('Enter variant label and price', isError: true);
      return;
    }
    setState(() {
      _variants.add(ProductVariant(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: label,
        price: price,
      ));
      _variantLabelCtrl.clear();
      _variantPriceCtrl.clear();
    });
  }

  void _removeVariant(int index) =>
      setState(() => _variants.removeAt(index));

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:
      Text(msg, style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.caramel,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ── Build ──────────────────────────────────────────────────────────────────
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
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                  children: [
                    _buildMediaSection(),
                    const SizedBox(height: 20),
                    _buildBasicInfo(),
                    const SizedBox(height: 20),
                    _buildPricingSection(),
                    const SizedBox(height: 20),
                    _buildVariantsSection(),
                    const SizedBox(height: 20),
                    _buildDietarySection(),
                    const SizedBox(height: 20),
                    _buildBadgesSection(),
                    const SizedBox(height: 20),
                    _buildAvailabilitySection(),
                    if (_isEditing) ...[
                      const SizedBox(height: 28),
                      _buildDeleteButton(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildSaveBar(),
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
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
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
            child: Text(
              _isEditing ? 'Edit Item' : 'Add New Item',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight,
              ),
            ),
          ),
          if (_isEditing)
            GestureDetector(
              onTap: _confirmDelete,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3), width: 0.8),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    size: 18, color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }

  // ── Media Section ──────────────────────────────────────────────────────────
  Widget _buildMediaSection() {
    return _Section(
      title: 'Media',
      subtitle: 'Up to 3 images (1 req.), 1 Video optional',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Image list
                ..._imagePaths.asMap().entries.map((e) {
                  return Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(File(e.value), fit: BoxFit.cover),
                        ),
                      ),
                      Positioned(
                        top: 4, right: 16,
                        child: GestureDetector(
                          onTap: () => _removeImage(e.key),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, size: 12, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                // Add Image btn
                if (_imagePaths.length < 3)
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 100, height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderLight, style: BorderStyle.solid),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, color: AppColors.mutedLight),
                          SizedBox(height: 4),
                          Text('Add Image', style: TextStyle(fontSize: 10, color: AppColors.mutedLight)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Existing images if editing
          if (_isEditing && _imagePaths.isEmpty && widget.product!.imageUrls.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text('Note: Adding new images will replace existing ones.', 
                style: GoogleFonts.jost(fontSize: 11, color: AppColors.caramel, fontStyle: FontStyle.italic)),
            ),
          // Video picker
          GestureDetector(
            onTap: _pickVideo,
            child: Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight, width: 0.8),
              ),
              child: _videoPath != null
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.success),
                        const SizedBox(width: 8),
                        Text('Video Selected', style: GoogleFonts.jost(fontSize: 13, color: AppColors.success)),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => setState(() => _videoPath = null),
                          child: const Icon(Icons.close, size: 18, color: AppColors.mutedLight),
                        ),
                      ],
                    )
                  : (widget.product?.videoUrls.isNotEmpty ?? false)
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.video_library, color: AppColors.caramel),
                            const SizedBox(height: 4),
                            Text('Video Exists (Tap to replace)', style: GoogleFonts.jost(fontSize: 12, color: AppColors.caramel)),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.videocam_outlined, color: AppColors.mutedLight),
                            const SizedBox(height: 4),
                            Text('Add Video (Optional)', style: GoogleFonts.jost(fontSize: 12, color: AppColors.mutedLight)),
                          ],
                        ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Basic Info ─────────────────────────────────────────────────────────────
  Widget _buildBasicInfo() {
    return _Section(
      title: 'Basic Info',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldLabel('Item Name'),
          const SizedBox(height: 7),
          TextFormField(
            controller: _nameCtrl,
            style: GoogleFonts.jost(fontSize: 14, color: AppColors.inkLight),
            decoration: _inputDec(hint: 'e.g. Chocolate Truffle Cake'),
            validator: (v) =>
            v == null || v.trim().isEmpty ? 'Enter item name' : null,
          ),
          const SizedBox(height: 16),
          _FieldLabel('Description'),
          const SizedBox(height: 7),
          TextFormField(
            controller: _descCtrl,
            maxLines: 3,
            style: GoogleFonts.jost(fontSize: 14, color: AppColors.inkLight),
            decoration:
            _inputDec(hint: 'Describe your item — ingredients, occasion...'),
            validator: (v) =>
            v == null || v.trim().isEmpty ? 'Enter description' : null,
          ),
          const SizedBox(height: 16),
          _FieldLabel('Category'),
          const SizedBox(height: 7),
          _CategoryPicker(
            selectedId: _selectedCategoryId,
            onSelected: (id, name) => setState(() {
              _selectedCategoryId = id;
              _selectedCategoryName = name;
            }),
          ),
          const SizedBox(height: 16),
          _FieldLabel('Status'),
          const SizedBox(height: 7),
          _StatusPicker(
            value: _status,
            onChanged: (s) => setState(() => _status = s),
          ),
        ],
      ),
    );
  }

  // ── Pricing ────────────────────────────────────────────────────────────────
  Widget _buildPricingSection() {
    return _Section(
      title: 'Pricing',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Base Price (₹)'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _basePriceCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: GoogleFonts.jost(
                          fontSize: 14, color: AppColors.inkLight),
                      decoration: _inputDec(hint: '0'),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (double.tryParse(v) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Discount Price (₹)'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _discountPriceCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: GoogleFonts.jost(
                          fontSize: 14, color: AppColors.inkLight),
                      decoration: _inputDec(hint: 'Optional'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Prep Time (hours)'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _prepTimeCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: GoogleFonts.jost(
                          fontSize: 14, color: AppColors.inkLight),
                      decoration: _inputDec(hint: '24'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Max Orders/Day'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _maxOrdersCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: GoogleFonts.jost(
                          fontSize: 14, color: AppColors.inkLight),
                      decoration: _inputDec(hint: 'Unlimited'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Variants ───────────────────────────────────────────────────────────────
  Widget _buildVariantsSection() {
    return _Section(
      title: 'Size Variants',
      subtitle: 'e.g. 500g, 1kg, 6 inch, 8 inch',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Existing variants
          if (_variants.isNotEmpty) ...[
            ..._variants.asMap().entries.map((e) {
              final i = e.key;
              final v = e.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAltLight,
                  borderRadius: BorderRadius.circular(10),
                  border:
                  Border.all(color: AppColors.borderLight, width: 0.8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.label,
                              style: GoogleFonts.jost(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkLight)),
                          Text('₹${v.price.toInt()}',
                              style: GoogleFonts.jost(
                                  fontSize: 12, color: AppColors.caramel)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _removeVariant(i),
                      child: const Icon(Icons.close_rounded,
                          size: 16, color: AppColors.mutedLight),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
          ],

          // Add variant row
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Label'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _variantLabelCtrl,
                      style: GoogleFonts.jost(
                          fontSize: 14, color: AppColors.inkLight),
                      decoration: _inputDec(hint: '500g'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Price (₹)'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _variantPriceCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: GoogleFonts.jost(
                          fontSize: 14, color: AppColors.inkLight),
                      decoration: _inputDec(hint: '450'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _addVariant,
                child: Container(
                  width: 44,
                  height: 48,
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
        ],
      ),
    );
  }

  // ── Dietary ────────────────────────────────────────────────────────────────
  Widget _buildDietarySection() {
    return _Section(
      title: 'Dietary & Allergens',
      child: Column(
        children: [
          _ToggleRow(
            label: 'Eggless',
            sublabel: 'No eggs used',
            value: _isEggless,
            onChanged: (v) => setState(() => _isEggless = v),
          ),
          _ToggleRow(
            label: 'Vegan',
            sublabel: 'No animal products',
            value: _isVegan,
            onChanged: (v) => setState(() => _isVegan = v),
          ),
          _ToggleRow(
            label: 'Gluten Free',
            sublabel: 'No gluten ingredients',
            value: _isGlutenFree,
            onChanged: (v) => setState(() => _isGlutenFree = v),
          ),
          _ToggleRow(
            label: 'Contains Nuts',
            sublabel: 'Allergen warning',
            value: _containsNuts,
            onChanged: (v) => setState(() => _containsNuts = v),
          ),
          _ToggleRow(
            label: 'Contains Dairy',
            sublabel: 'Milk, cream, butter',
            value: _containsDairy,
            onChanged: (v) => setState(() => _containsDairy = v),
            isLast: true,
          ),
        ],
      ),
    );
  }

  // ── Badges ─────────────────────────────────────────────────────────────────
  Widget _buildBadgesSection() {
    return _Section(
      title: 'Badges & Visibility',
      child: Column(
        children: [
          _ToggleRow(
            label: 'Featured',
            sublabel: 'Show in featured banner',
            value: _isFeatured,
            onChanged: (v) => setState(() => _isFeatured = v),
          ),
          _ToggleRow(
            label: 'New Arrival',
            sublabel: 'Show "New" badge',
            value: _isNewArrival,
            onChanged: (v) => setState(() => _isNewArrival = v),
          ),
          _ToggleRow(
            label: 'Best Seller',
            sublabel: 'Show "Best Seller" badge',
            value: _isBestSeller,
            onChanged: (v) => setState(() => _isBestSeller = v),
          ),
          _ToggleRow(
            label: 'Custom Message',
            sublabel: 'Allow "Write on cake" text',
            value: _allowCustomMessage,
            onChanged: (v) => setState(() => _allowCustomMessage = v),
            isLast: true,
          ),
        ],
      ),
    );
  }

  // ── Availability ───────────────────────────────────────────────────────────
  Widget _buildAvailabilitySection() {
    return _Section(
      title: 'Availability',
      child: _ToggleRow(
        label: 'Requires Pre-Order',
        sublabel: 'Customer must order in advance',
        value: _requiresPreOrder,
        onChanged: (v) => setState(() => _requiresPreOrder = v),
        isLast: true,
      ),
    );
  }

  // ── Delete button ──────────────────────────────────────────────────────────
  Widget _buildDeleteButton() {
    return GestureDetector(
      onTap: _confirmDelete,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: AppColors.error.withValues(alpha: 0.3), width: 0.8),
        ),
        child: Center(
          child: Text(
            'Delete Item',
            style: GoogleFonts.jost(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.error,
            ),
          ),
        ),
      ),
    );
  }

  // ── Save Bar ───────────────────────────────────────────────────────────────
  Widget _buildSaveBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, MediaQuery.of(context).padding.bottom + 14),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        border: Border(top: BorderSide(color: AppColors.borderLight, width: 0.8)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.caramel,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          child: _isSaving
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Colors.white),
          )
              : Text(
            _isEditing ? 'Save Changes' : 'Add Item',
            style: GoogleFonts.jost(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white),
          ),
        ),
      ),
    );
  }

  // ── Input decoration helper ────────────────────────────────────────────────
  InputDecoration _inputDec({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
      GoogleFonts.jost(fontSize: 13, color: AppColors.hintLight),
      filled: true,
      fillColor: AppColors.surfaceLight,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight, width: 0.8),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight, width: 0.8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.caramel, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}

// =============================================================================
// CATEGORY PICKER
// =============================================================================

class _CategoryPicker extends StatelessWidget {
  final String? selectedId;
  final void Function(String id, String name) onSelected;

  const _CategoryPicker(
      {required this.selectedId, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<ProductProvider>().categories;

    if (categories.isEmpty) {
      return GestureDetector(
        onTap: () => _showPicker(context, categories),
        child: _pickerBox(context, 'Loading categories...', isEmpty: true),
      );
    }

    final selected =
        categories.where((c) => c.id == selectedId).firstOrNull;

    return GestureDetector(
      onTap: () => _showPicker(context, categories),
      child: _pickerBox(
        context,
        selected != null
            ? '${selected.iconEmoji}  ${selected.name}'
            : 'Select a category',
        isEmpty: selected == null,
      ),
    );
  }

  Widget _pickerBox(BuildContext context, String text,
      {required bool isEmpty}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.jost(
                fontSize: 14,
                color: isEmpty ? AppColors.hintLight : AppColors.inkLight,
              ),
            ),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded,
              size: 18, color: AppColors.mutedLight),
        ],
      ),
    );
  }

  void _showPicker(BuildContext context, List<CategoryModel> categories) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CategorySheet(
          categories: categories, onSelected: onSelected),
    );
  }
}

class _CategorySheet extends StatelessWidget {
  final List<CategoryModel> categories;
  final void Function(String id, String name) onSelected;

  const _CategorySheet(
      {required this.categories, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select Category',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 16),
          ...categories.map((cat) => GestureDetector(
            onTap: () {
              onSelected(cat.id, cat.name);
              Navigator.pop(context);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 14),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.borderLight, width: 0.8),
              ),
              child: Text(
                '${cat.iconEmoji}  ${cat.name}',
                style: GoogleFonts.jost(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkLight),
              ),
            ),
          )),
        ],
      ),
    );
  }
}

// =============================================================================
// STATUS PICKER
// =============================================================================

class _StatusPicker extends StatelessWidget {
  final ProductStatus value;
  final ValueChanged<ProductStatus> onChanged;

  const _StatusPicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final options = [
      (ProductStatus.active, 'Active', AppColors.success),
      (ProductStatus.outOfStock, 'Out of Stock', AppColors.warning),
      (ProductStatus.hidden, 'Hidden', AppColors.mutedLight),
    ];

    return Row(
      children: options.map((opt) {
        final selected = value == opt.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(opt.$1),
            child: Container(
              margin: EdgeInsets.only(
                  right: opt.$1 == ProductStatus.hidden ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? opt.$3.withValues(alpha: 0.12)
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? opt.$3 : AppColors.borderLight,
                  width: selected ? 1.2 : 0.8,
                ),
              ),
              child: Center(
                child: Text(
                  opt.$2,
                  style: GoogleFonts.jost(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: selected ? opt.$3 : AppColors.mutedLight,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _Section(
      {required this.title, this.subtitle, required this.child});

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
              Text(
                title,
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Text(
                  subtitle!,
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label, sublabel;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isLast;

  const _ToggleRow({
    required this.label,
    required this.sublabel,
    required this.value,
    required this.onChanged,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkLight)),
                  Text(sublabel,
                      style: GoogleFonts.jost(
                          fontSize: 11, color: AppColors.mutedLight)),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: AppColors.caramel,
              activeTrackColor: AppColors.caramel.withValues(alpha: 0.25),
              inactiveThumbColor: AppColors.mutedLight,
              inactiveTrackColor: AppColors.borderLight,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
        if (!isLast) ...[
          const SizedBox(height: 4),
          const Divider(color: AppColors.borderLight, thickness: 0.5),
          const SizedBox(height: 4),
        ],
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: GoogleFonts.jost(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.ink2Light,
      letterSpacing: 0.04,
    ),
  );
}

// =============================================================================
// DELETE CONFIRMATION DIALOG
// =============================================================================

class _DeleteDialog extends StatelessWidget {
  final String name;
  const _DeleteDialog({required this.name});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error, size: 24),
            ),
            const SizedBox(height: 16),
            Text(
              'Delete Item?',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '"$name" will be permanently removed from your menu.',
              textAlign: TextAlign.center,
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight, height: 1.4),
            ),
            const SizedBox(height: 24),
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
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text('Cancel',
                        style: GoogleFonts.jost(
                            fontSize: 14, color: AppColors.inkLight)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text('Delete',
                        style: GoogleFonts.jost(
                            fontSize: 14,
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
