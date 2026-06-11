// =============================================================================
// IMAGE PICKER WIDGET — Cloudinary integration
// Supports: pick from gallery/camera, single/multi image, upload progress
// =============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme/app_colors.dart';
import '../services/cloudinary_service.dart';
import '../core/constants/app_constants.dart';

// =============================================================================
// MULTI-IMAGE PICKER (For Products)
// =============================================================================

class MultiImagePicker extends StatefulWidget {
  final List<String> existingUrls;
  final void Function(List<String> uploadedUrls) onChanged;
  final String productId;
  final int maxImages;

  const MultiImagePicker({
    super.key,
    required this.productId,
    required this.onChanged,
    this.existingUrls = const [],
    this.maxImages = AppConstants.maxProductImages,
  });

  @override
  State<MultiImagePicker> createState() => _MultiImagePickerState();
}

class _MultiImagePickerState extends State<MultiImagePicker> {
  final ImagePicker _picker = ImagePicker();
  late List<String> _uploadedUrls;
  final List<_PendingImage> _pending = [];
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    _uploadedUrls = List.from(widget.existingUrls);
  }

  int get _totalCount => _uploadedUrls.length + _pending.length;
  bool get _canAdd => _totalCount < widget.maxImages;

  Future<void> _pickFromGallery() async {
    if (!_canAdd || _isPicking) return;
    setState(() => _isPicking = true);

    final List<XFile> pickedFiles = await _picker.pickMultiImage(imageQuality: 80);
    setState(() => _isPicking = false);

    if (pickedFiles.isEmpty) return;

    for (var xFile in pickedFiles) {
      if (_totalCount >= widget.maxImages) break;
      final pending = _PendingImage(file: File(xFile.path));
      setState(() => _pending.add(pending));
      _uploadImage(pending);
    }
  }

  Future<void> _pickFromCamera() async {
    if (!_canAdd || _isPicking) return;
    setState(() => _isPicking = true);

    final XFile? xFile = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    setState(() => _isPicking = false);

    if (xFile == null) return;

    final pending = _PendingImage(file: File(xFile.path));
    setState(() => _pending.add(pending));
    _uploadImage(pending);
  }

  Future<void> _uploadImage(_PendingImage pending) async {
    final url = await CloudinaryService.uploadFile(pending.file);

    if (!mounted) return;

    if (url != null) {
      setState(() {
        _pending.remove(pending);
        _uploadedUrls.add(url);
      });
      widget.onChanged(List.from(_uploadedUrls));
    } else {
      setState(() {
        pending.failed = true;
      });
    }
  }

  void _removeUploaded(String url) {
    setState(() => _uploadedUrls.remove(url));
    widget.onChanged(List.from(_uploadedUrls));
  }

  void _showSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Add Photo', style: GoogleFonts.cormorantGaramond(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _SourceTile(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: () { Navigator.pop(context); _pickFromGallery(); })),
                  const SizedBox(width: 14),
                  Expanded(child: _SourceTile(icon: Icons.camera_alt_outlined, label: 'Camera', onTap: () { Navigator.pop(context); _pickFromCamera(); })),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Product Photos', style: GoogleFonts.cormorantGaramond(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.inkLight)),
            const SizedBox(width: 8),
            Text('($_totalCount/${widget.maxImages})', style: GoogleFonts.jost(fontSize: 12, color: AppColors.mutedLight)),
          ],
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10),
          itemCount: _totalCount + (_canAdd ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _totalCount) return _AddCell(onTap: _showSourceSheet, isPicking: _isPicking);
            if (index < _uploadedUrls.length) {
              final url = _uploadedUrls[index];
              return _UploadedCell(url: url, isThumbnail: index == 0, onRemove: () => _removeUploaded(url));
            }
            final pending = _pending[index - _uploadedUrls.length];
            return _PendingCell(pending: pending, onRemove: () => setState(() => _pending.remove(pending)));
          },
        ),
      ],
    );
  }
}

// =============================================================================
// SINGLE IMAGE PICKER (For Profile)
// =============================================================================

class SingleImagePicker extends StatefulWidget {
  final String? existingUrl;
  final String userId;
  final void Function(String? url) onChanged;
  final bool isCircle;
  final double size;

  const SingleImagePicker({
    super.key,
    required this.userId,
    required this.onChanged,
    this.existingUrl,
    this.isCircle = true,
    this.size = 90,
  });

  @override
  State<SingleImagePicker> createState() => _SingleImagePickerState();
}

class _SingleImagePickerState extends State<SingleImagePicker> {
  String? _currentUrl;
  bool _uploading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.existingUrl;
  }

  Future<void> _pick() async {
    setState(() { _uploading = true; _failed = false; });
    final url = await CloudinaryService.pickAndUpload();
    if (!mounted) return;
    if (url != null) {
      setState(() { _currentUrl = url; _uploading = false; });
      widget.onChanged(url);
    } else {
      setState(() { _uploading = false; _failed = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = widget.isCircle ? BorderRadius.circular(widget.size / 2) : BorderRadius.circular(16);
    return GestureDetector(
      onTap: _uploading ? null : _pick,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: widget.size, height: widget.size,
            decoration: BoxDecoration(borderRadius: borderRadius, border: Border.all(color: AppColors.caramelLight, width: 2), color: AppColors.surfaceAltLight),
            child: ClipRRect(borderRadius: borderRadius, child: _buildImage()),
          ),
          if (_uploading) Positioned.fill(child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.caramel))),
          if (!_uploading) Container(width: 26, height: 26, decoration: BoxDecoration(color: _failed ? AppColors.error : AppColors.caramel, shape: BoxShape.circle, border: Border.all(color: AppColors.surfaceLight, width: 2)), child: Icon(_failed ? Icons.refresh_rounded : Icons.camera_alt_outlined, size: 12, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildImage() {
    if (_currentUrl != null) return Image.network(_currentUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _placeholder());
    return _placeholder();
  }

  Widget _placeholder() => Center(child: Icon(Icons.person_outline_rounded, size: widget.size * 0.38, color: AppColors.caramelLight));
}

class _PendingImage {
  final File file;
  bool failed = false;
  _PendingImage({required this.file});
}

class _AddCell extends StatelessWidget {
  final VoidCallback onTap;
  final bool isPicking;
  const _AddCell({required this.onTap, required this.isPicking});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: AppColors.surfaceAltLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.caramel.withValues(alpha: 0.4), width: 1.2)),
        child: Center(child: isPicking ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.caramel)) : Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_photo_alternate_outlined, size: 26, color: AppColors.caramel), const SizedBox(height: 5), Text('Add Photo', style: GoogleFonts.jost(fontSize: 10, color: AppColors.caramel))])),
      ),
    );
  }
}

class _UploadedCell extends StatelessWidget {
  final String url;
  final bool isThumbnail;
  final VoidCallback onRemove;
  const _UploadedCell({required this.url, required this.isThumbnail, required this.onRemove});
  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: AppColors.surfaceAltLight, child: const Icon(Icons.broken_image_outlined, size: 28, color: AppColors.hintLight)))),
      if (isThumbnail) Positioned(bottom: 6, left: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: AppColors.caramel, borderRadius: BorderRadius.circular(6)), child: Text('Cover', style: GoogleFonts.jost(fontSize: 8, fontWeight: FontWeight.w700, color: Colors.white)))),
      Positioned(top: 5, right: 5, child: GestureDetector(onTap: onRemove, child: Container(width: 22, height: 22, decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle), child: const Icon(Icons.close_rounded, size: 13, color: Colors.white)))),
    ]);
  }
}

class _PendingCell extends StatelessWidget {
  final _PendingImage pending;
  final VoidCallback onRemove;
  const _PendingCell({required this.pending, required this.onRemove});
  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(pending.file, fit: BoxFit.cover)),
      ClipRRect(borderRadius: BorderRadius.circular(14), child: Container(color: Colors.black.withValues(alpha: 0.45), child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))),
      Positioned(top: 5, right: 5, child: GestureDetector(onTap: onRemove, child: Container(width: 22, height: 22, decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle), child: const Icon(Icons.close_rounded, size: 13, color: Colors.white)))),
    ]);
  }
}

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SourceTile({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(padding: const EdgeInsets.symmetric(vertical: 20), decoration: BoxDecoration(color: AppColors.surfaceAltLight, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderLight, width: 0.8)), child: Column(children: [Icon(icon, size: 28, color: AppColors.caramel), const SizedBox(height: 8), Text(label, style: GoogleFonts.jost(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.inkLight))])),
    );
  }
}
