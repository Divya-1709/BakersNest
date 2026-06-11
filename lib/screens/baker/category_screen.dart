// =============================================================================
// CATEGORY MANAGEMENT SCREEN — WITH CLOUDINARY UPLOAD
// =============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../../models/category_model.dart';
import '../../services/cloudinary_service.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _categories => _db.collection('categories');

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildList()),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openSheet(context, null),
          backgroundColor: AppColors.caramel,
          elevation: 2,
          label: Text('Add Category',
              style: GoogleFonts.jost(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          icon:
          const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        ),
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
                Text('Categories',
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight)),
                Text('Organise your menu with Cloudinary',
                    style: GoogleFonts.jost(
                        fontSize: 12, color: AppColors.mutedLight)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Category list ──────────────────────────────────────────────────────────
  Widget _buildList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _categories.orderBy('sortOrder').snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(
                  color: AppColors.caramel, strokeWidth: 2));
        }

        final docs = snap.data?.docs ?? [];

        if (docs.isEmpty) {
          return _EmptyState(onAdd: () => _openSheet(context, null));
        }

        return ReorderableListView.builder(
          padding:
          const EdgeInsets.fromLTRB(20, 12, 20, 120),
          itemCount: docs.length,
          onReorder: (oldIndex, newIndex) =>
              _reorder(docs, oldIndex, newIndex),
          proxyDecorator: (child, index, animation) =>
              Material(color: Colors.transparent, child: child),
          itemBuilder: (context, i) {
            final cat = CategoryModel.fromFirestore(docs[i]);
            return _CategoryTile(
              key: ValueKey(cat.id),
              category: cat,
              onEdit: () => _openSheet(context, cat),
              onDelete: () => _confirmDelete(cat),
              onToggle: (v) => _toggleActive(cat.id, v),
            );
          },
        );
      },
    );
  }

  // ── Reorder ────────────────────────────────────────────────────────────────
  Future<void> _reorder(List<QueryDocumentSnapshot> docs,
      int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final batch = _db.batch();
    final reordered = List.from(docs);
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);
    for (int i = 0; i < reordered.length; i++) {
      batch.update(reordered[i].reference, {'sortOrder': i});
    }
    await batch.commit();
  }

  Future<void> _toggleActive(String id, bool isActive) async {
    await _categories.doc(id).update({'isActive': isActive});
  }

  Future<void> _confirmDelete(CategoryModel cat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteDialog(name: cat.name),
    );
    if (confirmed == true) {
      // Cloudinary deletion is typically done via Admin API (not safe for client)
      // So we skip it here and just delete the Firestore doc.
      await _categories.doc(cat.id).delete();
      if (mounted) _showSnack('Category deleted');
    }
  }

  // ── Bottom sheet ───────────────────────────────────────────────────────────
  void _openSheet(BuildContext context, CategoryModel? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategorySheet(
        existing: existing,
        onSave: (name, imageUrl, isActive) async {
          if (existing == null) {
            final count = await _categories.get();
            await _categories.add({
              'name': name,
              'iconEmoji': '',
              'imageUrl': imageUrl,
              'isActive': isActive,
              'sortOrder': count.docs.length,
            });
            if (mounted) _showSnack('Category added');
          } else {
            final updates = <String, dynamic>{
              'name': name,
              'isActive': isActive,
            };
            if (imageUrl != null) updates['imageUrl'] = imageUrl;
            await _categories.doc(existing.id).update(updates);
            if (mounted) _showSnack('Category updated');
          }
        },
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.caramel,
      behavior: SnackBarBehavior.floating,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }
}

// =============================================================================
// CATEGORY TILE — with photo thumbnail
// =============================================================================

class _CategoryTile extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  const _CategoryTile({
    super.key,
    required this.category,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Row(
        children: [
          // Drag handle
          const Icon(Icons.drag_handle_rounded,
              size: 18, color: AppColors.mutedLight),
          const SizedBox(width: 10),

          // Category photo thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: category.imageUrl != null
                ? CachedNetworkImage(
              imageUrl: category.imageUrl!,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              placeholder: (_, __) => _photoPlaceholder(category),
              errorWidget: (_, __, ___) =>
                  _photoPlaceholder(category),
            )
                : _photoPlaceholder(category),
          ),
          const SizedBox(width: 12),

          // Name + status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.name,
                    style: GoogleFonts.jost(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkLight)),
                Text(
                  category.isActive
                      ? 'Visible to customers'
                      : 'Hidden',
                  style: GoogleFonts.jost(
                      fontSize: 11,
                      color: category.isActive
                          ? AppColors.pistachio
                          : AppColors.mutedLight),
                ),
              ],
            ),
          ),

          // Active toggle
          Switch(
            value: category.isActive,
            onChanged: onToggle,
            activeColor: AppColors.pistachio,
            activeTrackColor:
            AppColors.pistachio.withValues(alpha: 0.25),
            inactiveThumbColor: AppColors.mutedLight,
            inactiveTrackColor: AppColors.borderLight,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),

          // Edit
          GestureDetector(
            onTap: onEdit,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.borderLight, width: 0.5),
              ),
              child: const Icon(Icons.edit_outlined,
                  size: 15, color: AppColors.mutedLight),
            ),
          ),
          const SizedBox(width: 6),

          // Delete
          GestureDetector(
            onTap: onDelete,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                    width: 0.5),
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  size: 15, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoPlaceholder(CategoryModel cat) {
    return Container(
      width: 52,
      height: 52,
      color: AppColors.surfaceAltLight,
      child: Center(
        child: cat.iconEmoji.isNotEmpty
            ? Text(cat.iconEmoji,
            style: const TextStyle(fontSize: 22))
            : const Icon(Icons.image_outlined,
            size: 20, color: AppColors.hintLight),
      ),
    );
  }
}

// =============================================================================
// ADD / EDIT BOTTOM SHEET — with photo upload
// =============================================================================

class _CategorySheet extends StatefulWidget {
  final CategoryModel? existing;
  final Future<void> Function(
      String name, String? imageUrl, bool isActive) onSave;

  const _CategorySheet(
      {required this.existing, required this.onSave});

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  final _nameCtrl = TextEditingController();
  bool _isActive = true;
  bool _isSaving = false;
  bool _isPickingImage = false;

  String? _newUploadedUrl;
  String? _existingImageUrl;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!.name;
      _isActive = widget.existing!.isActive;
      _existingImageUrl = widget.existing!.imageUrl;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  // ── Pick and Upload ────────────────────────────────────────────────────────
  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            Text('Choose Photo',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 14),
            _PickerRow(
              icon: Icons.photo_library_outlined,
              label: 'Choose from Gallery',
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            const SizedBox(height: 8),
            _PickerRow(
              icon: Icons.camera_alt_outlined,
              label: 'Take a Photo',
              onTap: () => Navigator.pop(context, 'camera'),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    setState(() => _isPickingImage = true);

    String? url;
    if (source == 'gallery') {
      url = await CloudinaryService.pickAndUpload();
    } else {
      url = await CloudinaryService.pickFromCameraAndUpload();
    }

    setState(() {
      _isPickingImage = false;
      if (url != null) _newUploadedUrl = url;
    });
  }

  // ── Save ───────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showError('Please enter a category name');
      return;
    }

    if (_newUploadedUrl == null && _existingImageUrl == null) {
      _showError('Please add a category photo');
      return;
    }

    setState(() => _isSaving = true);

    await widget.onSave(name, _newUploadedUrl ?? _existingImageUrl, _isActive);
    if (mounted) Navigator.pop(context);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: AppColors.error,
      behavior: SnackBarBehavior.floating,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final currentPhoto = _newUploadedUrl ?? _existingImageUrl;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding:
        EdgeInsets.fromLTRB(24, 24, 24, bottom + 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),

            Text(
              isEditing ? 'Edit Category' : 'New Category',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight),
            ),
            const SizedBox(height: 20),

            // ── Photo picker ─────────────────────────────────────────────────
            Text('Category Photo (Cloudinary)',
                style: GoogleFonts.jost(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2Light)),
            const SizedBox(height: 10),

            GestureDetector(
              onTap: _isPickingImage ? null : _pickImage,
              child: Container(
                width: double.infinity,
                height: 160,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAltLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: currentPhoto != null
                        ? AppColors.caramel.withValues(alpha: 0.4)
                        : AppColors.borderLight,
                    width: currentPhoto != null ? 1.5 : 1,
                  ),
                ),
                child: _isPickingImage
                    ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.caramel, strokeWidth: 2))
                    : currentPhoto != null
                    ? Stack(
                  children: [
                    ClipRRect(
                      borderRadius:
                      BorderRadius.circular(15),
                      child: CachedNetworkImage(
                        imageUrl: currentPhoto,
                        width: double.infinity,
                        height: 160,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.edit_outlined, size: 12, color: Colors.white),
                              const SizedBox(width: 4),
                              Text('Change', style: GoogleFonts.jost(fontSize: 11, color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.borderLight,
                            width: 0.8),
                      ),
                      child: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 22,
                          color: AppColors.caramel),
                    ),
                    const SizedBox(height: 10),
                    Text('Tap to upload to Cloudinary',
                        style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkLight)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Name field ───────────────────────────────────────────────────
            Text('Category Name',
                style: GoogleFonts.jost(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2Light)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              style: GoogleFonts.jost(
                  fontSize: 14, color: AppColors.inkLight),
              decoration: InputDecoration(
                hintText: 'e.g. Cakes, Cookies, Breads',
                hintStyle: GoogleFonts.jost(
                    fontSize: 13, color: AppColors.hintLight),
                filled: true,
                fillColor: AppColors.bgLight,
                prefixIcon: const Icon(Icons.label_outline_rounded,
                    size: 16, color: AppColors.mutedLight),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.borderLight, width: 0.8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.borderLight, width: 0.8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.caramel, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Visible toggle ───────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.bgLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.borderLight, width: 0.8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Visible to customers',
                            style: GoogleFonts.jost(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.inkLight)),
                        Text(
                            'Show this category on the home screen',
                            style: GoogleFonts.jost(
                                fontSize: 11,
                                color: AppColors.mutedLight)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                    activeColor: AppColors.pistachio,
                    activeTrackColor:
                    AppColors.pistachio.withValues(alpha: 0.25),
                    inactiveThumbColor: AppColors.mutedLight,
                    inactiveTrackColor: AppColors.borderLight,
                    materialTapTargetSize:
                    MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Save button ──────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.caramel,
                  disabledBackgroundColor: AppColors.borderLight,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : Text(
                  isEditing ? 'Save Changes' : 'Add Category',
                  style: GoogleFonts.jost(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// EMPTY STATE
// =============================================================================

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Icon(Icons.photo_library_outlined,
                  size: 32, color: AppColors.caramel),
            ),
            const SizedBox(height: 16),
            Text('No categories yet',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 6),
            Text(
                'Add categories with Cloudinary photos',
                textAlign: TextAlign.center,
                style: GoogleFonts.jost(
                    fontSize: 13, color: AppColors.mutedLight)),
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
              child: Text('Add First Category',
                  style: GoogleFonts.jost(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// DELETE DIALOG
// =============================================================================

class _DeleteDialog extends StatelessWidget {
  final String name;
  const _DeleteDialog({required this.name});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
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
            Text('Delete "$name"?',
                textAlign: TextAlign.center,
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 8),
            Text(
                'The category record will be removed.',
                textAlign: TextAlign.center,
                style: GoogleFonts.jost(
                    fontSize: 12,
                    color: AppColors.mutedLight,
                    height: 1.5)),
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
                      padding:
                      const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('Cancel',
                        style: GoogleFonts.jost(
                            fontSize: 13,
                            color: AppColors.inkLight)),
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
                      padding:
                      const EdgeInsets.symmetric(vertical: 12),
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

// =============================================================================
// PICKER ROW WIDGET
// =============================================================================

class _PickerRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PickerRow(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surfaceAltLight,
          borderRadius: BorderRadius.circular(12),
          border:
          Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 16, color: AppColors.caramel),
            ),
            const SizedBox(width: 12),
            Text(label,
                style: GoogleFonts.jost(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkLight)),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded,
                size: 16, color: AppColors.hintLight),
          ],
        ),
      ),
    );
  }
}
