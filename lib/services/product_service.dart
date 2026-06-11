import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import 'cloudinary_service.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _products => _db.collection('products');
  CollectionReference get _categories => _db.collection('categories');

  // ── Customer: real-time streams ───────────────────────────────────────────

  Stream<List<ProductModel>> getAvailableProductsStream() {
    return _products
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snap) {
          final products = snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
          products.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          return products;
        });
  }

  Stream<List<ProductModel>> getProductsByCategoryStream(String categoryId) {
    return _products
        .where('categoryId', isEqualTo: categoryId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snap) {
          final products = snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
          products.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          return products;
        });
  }

  Future<List<ProductModel>> getFeaturedProducts() async {
    final snap = await _products
        .where('isFeatured', isEqualTo: true)
        .where('status', isEqualTo: 'active')
        .get();
    
    final products = snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
    products.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return products;
  }

  Future<List<ProductModel>> getBestSellers() async {
    final snap = await _products
        .where('isBestSeller', isEqualTo: true)
        .where('status', isEqualTo: 'active')
        .limit(10)
        .get();
    return snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
  }

  Future<List<ProductModel>> getNewArrivals() async {
    final snap = await _products
        .where('isNewArrival', isEqualTo: true)
        .where('status', isEqualTo: 'active')
        .get();
    
    final products = snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
    products.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return products.take(10).toList();
  }

  Future<ProductModel?> getProductById(String productId) async {
    final doc = await _products.doc(productId).get();
    if (!doc.exists) return null;
    return ProductModel.fromFirestore(doc);
  }

  // ── Search ────────────────────────────────────────────────────────────────

  Future<List<ProductModel>> searchProducts(String query) async {
    if (query.trim().isEmpty) return [];
    final q = query.toLowerCase();

    final snap = await _products.where('status', isEqualTo: 'active').get();
    return snap.docs
        .map((d) => ProductModel.fromFirestore(d))
        .where((p) => p.matchesSearch(q))
        .toList();
  }

  // ── Favourites ────────────────────────────────────────────────────────────

  Future<List<ProductModel>> getFavoriteProducts(
      List<String> productIds) async {
    if (productIds.isEmpty) return [];

    final List<ProductModel> results = [];
    for (int i = 0; i < productIds.length; i += 10) {
      final chunk = productIds.sublist(
          i, i + 10 > productIds.length ? productIds.length : i + 10);
      final snap =
      await _products.where(FieldPath.documentId, whereIn: chunk).get();
      results.addAll(snap.docs.map((d) => ProductModel.fromFirestore(d)));
    }
    return results;
  }

  Future<void> toggleFavorite({
    required String userId,
    required String productId,
    required bool isCurrentlyFavorite,
  }) async {
    final userRef = _db.collection('users').doc(userId);
    if (isCurrentlyFavorite) {
      await userRef.update({
        'favouriteProductIds': FieldValue.arrayRemove([productId]),
      });
    } else {
      await userRef.update({
        'favouriteProductIds': FieldValue.arrayUnion([productId]),
      });
    }
  }

  // ── Baker: CRUD ───────────────────────────────────────────────────────────

  Stream<List<ProductModel>> getAllProductsForBakerStream() {
    return _products
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
        snap.docs.map((d) => ProductModel.fromFirestore(d)).toList());
  }

  Future<String> addProduct(ProductModel product, {List<String>? imagePaths, String? videoPath}) async {
    List<String> imageUrls = [];
    List<String> videoUrls = [];

    if (imagePaths != null && imagePaths.isNotEmpty) {
      for (String path in imagePaths) {
        final url = await CloudinaryService.uploadFile(File(path), resourceType: "image");
        if (url != null) imageUrls.add(url);
      }
    }

    if (videoPath != null) {
      final url = await CloudinaryService.uploadFile(File(videoPath), resourceType: "video");
      if (url != null) videoUrls.add(url);
    }

    final productWithUrls = product.copyWith(
      imageUrls: imageUrls,
      videoUrls: videoUrls,
    );
    final ref = await _products.add(productWithUrls.toFirestore());
    return ref.id;
  }

  Future<void> updateProduct(ProductModel product, {List<String>? newImagePaths, String? newVideoPath}) async {
    List<String> imageUrls = List.from(product.imageUrls);
    List<String> videoUrls = List.from(product.videoUrls);

    if (newImagePaths != null && newImagePaths.isNotEmpty) {
      imageUrls = []; // Reset if providing fresh list
      for (String path in newImagePaths) {
        final url = await CloudinaryService.uploadFile(File(path), resourceType: "image");
        if (url != null) imageUrls.add(url);
      }
    }

    if (newVideoPath != null) {
      final url = await CloudinaryService.uploadFile(File(newVideoPath), resourceType: "video");
      if (url != null) videoUrls = [url];
    }

    final updatedProduct = product.copyWith(
      imageUrls: imageUrls,
      videoUrls: videoUrls,
    );

    await _products.doc(updatedProduct.id).update(updatedProduct.toFirestore());
  }

  Future<void> toggleProductAvailability({
    required String productId,
    required bool isAvailable,
  }) async {
    await _products.doc(productId).update({
      'status': isAvailable ? 'active' : 'outOfStock',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProduct(String productId) async {
    await _products.doc(productId).delete();
  }

  // ── Baker settings ────────────────────────────────────────────────────────

  Stream<DocumentSnapshot> getBakerSettingsStream() {
    return _db.collection('settings').doc('baker').snapshots();
  }

  Future<void> updateBakerSettings(Map<String, dynamic> settings) async {
    await _db
        .collection('settings')
        .doc('baker')
        .set(settings, SetOptions(merge: true));
  }

  Future<void> toggleShopOpen(bool isOpen) async {
    await _db.collection('settings').doc('baker').set(
      {'isShopOpen': isOpen, 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  // ── Categories ────────────────────────────────────────────────────────────

  Stream<QuerySnapshot> getCategoriesStream() {
    return _categories
        .orderBy('sortOrder')
        .snapshots();
  }
}
