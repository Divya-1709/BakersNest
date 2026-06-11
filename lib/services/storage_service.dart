import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

// ─────────────────────────────────────────────────────────────────────────────
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // ── Image picking ─────────────────────────────────────────────────────────

  Future<File?> pickImageFromGallery() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return null;
    return File(picked.path);
  }

  Future<File?> pickImageFromCamera() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (picked == null) return null;
    return File(picked.path);
  }

  Future<List<File>> pickMultipleImages({int limit = 5}) async {
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    final files = picked.map((x) => File(x.path)).toList();
    return files.length > limit ? files.sublist(0, limit) : files;
  }

  // ── Upload helpers ────────────────────────────────────────────────────────

  Future<String?> _uploadFile({
    required File file,
    required String storagePath,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final ref = _storage.ref().child(storagePath);
      final task = ref.putFile(file);

      if (onProgress != null) {
        task.snapshotEvents.listen((snap) {
          final progress =
              snap.bytesTransferred / (snap.totalBytes == 0 ? 1 : snap.totalBytes);
          onProgress(progress);
        });
      }

      final snapshot = await task;
      return await snapshot.ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  // ── Product images ────────────────────────────────────────────────────────

  Future<String?> uploadProductImage(
      File file,
      String productId, {
        void Function(double)? onProgress,
      }) async {
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}.jpg';
    return _uploadFile(
      file: file,
      storagePath: 'products/$productId/$fileName',
      onProgress: onProgress,
    );
  }

  Future<List<String>> uploadProductImages(
      List<File> files,
      String productId, {
        void Function(double)? onProgress,
      }) async {
    final urls = <String>[];
    for (int i = 0; i < files.length; i++) {
      final url = await uploadProductImage(
        files[i],
        productId,
        onProgress: onProgress != null
            ? (p) => onProgress((i + p) / files.length)
            : null,
      );
      if (url != null) urls.add(url);
    }
    return urls;
  }

  // ── Profile photo ─────────────────────────────────────────────────────────

  Future<String?> uploadProfilePhoto(
      File file,
      String userId, {
        void Function(double)? onProgress,
      }) async {
    return _uploadFile(
      file: file,
      storagePath: 'users/$userId/profile.jpg',
      onProgress: onProgress,
    );
  }

  // ── Review photos ─────────────────────────────────────────────────────────

  Future<String?> uploadReviewPhoto(
      File file,
      String orderId,
      int index, {
        void Function(double)? onProgress,
      }) async {
    return _uploadFile(
      file: file,
      storagePath: 'reviews/$orderId/photo_$index.jpg',
      onProgress: onProgress,
    );
  }

  Future<List<String>> uploadReviewPhotos(
      List<File> files, String orderId) async {
    final urls = <String>[];
    for (int i = 0; i < files.length; i++) {
      final url = await uploadReviewPhoto(files[i], orderId, i);
      if (url != null) urls.add(url);
    }
    return urls;
  }

  // ── Category image ────────────────────────────────────────────────────────

  Future<String?> uploadCategoryImage(
      File file,
      String categoryId, {
        void Function(double)? onProgress,
      }) async {
    return _uploadFile(
      file: file,
      storagePath: 'categories/$categoryId/banner.jpg',
      onProgress: onProgress,
    );
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  Future<void> deleteImageByUrl(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (_) {
      // Ignore — file may already be deleted
    }
  }

  Future<void> deleteProductImages(String productId) async {
    try {
      final ref = _storage.ref().child('products/$productId');
      final list = await ref.listAll();
      for (final item in list.items) {
        await item.delete();
      }
    } catch (_) {}
  }
}