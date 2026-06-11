// ─────────────────────────────────────────────────────────────────────────────
// Product Provider — IMPROVED ERROR HANDLING
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  final ProductService _productService = ProductService();

  // ── State ──────────────────────────────────────────────────────────────────
  List<CategoryModel> _categories = [];
  List<ProductModel> _allProducts = [];
  List<ProductModel> _featuredProducts = [];
  List<ProductModel> _bestSellers = [];
  List<ProductModel> _newArrivals = [];
  List<ProductModel> _categoryProducts = [];
  List<ProductModel> _searchResults = [];
  List<ProductModel> _favoriteProducts = [];

  String? _selectedCategoryId;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isSearching = false;
  String? _errorMessage;

  // ── Stream subscriptions ───────────────────────────────────────────────────
  StreamSubscription? _allProductsSub;
  StreamSubscription? _categoriesSub;
  StreamSubscription? _categoryProductsSub;

  // ── Getters ────────────────────────────────────────────────────────────────
  List<CategoryModel> get categories => _categories;
  List<ProductModel> get allProducts => _allProducts;
  List<ProductModel> get featuredProducts => _featuredProducts;
  List<ProductModel> get bestSellers => _bestSellers;
  List<ProductModel> get newArrivals => _newArrivals;
  List<ProductModel> get categoryProducts => _categoryProducts;
  List<ProductModel> get searchResults => _searchResults;
  List<ProductModel> get favoriteProducts => _favoriteProducts;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;

  // ── Init home screen data ──────────────────────────────────────────────────
  Future<void> initHomeData() async {
    _setLoading(true);
    _clearError();

    try {
      // Load featured sections in parallel
      await Future.wait([
        _loadFeaturedProducts(),
        _loadBestSellers(),
        _loadNewArrivals(),
      ]).catchError((e) {
        debugPrint('ProductProvider: Error loading featured products: $e');
        _errorMessage = 'Connection error. Please check your internet.';
        return [null, null, null];
      });

      // Categories via stream
      _categoriesSub?.cancel();
      _categoriesSub = _productService.getCategoriesStream().listen(
        (snapshot) {
          _categories = snapshot.docs
              .map((d) => CategoryModel.fromFirestore(d))
              .where((c) => c.isActive)
              .toList();
          debugPrint('ProductProvider: Loaded ${_categories.length} categories');
          notifyListeners();
        },
        onError: (e) {
          debugPrint('ProductProvider: Category stream error: $e');
          _errorMessage = 'Failed to load categories: $e';
          notifyListeners();
        },
      );

      // Real-time product stream
      _allProductsSub?.cancel();
      _allProductsSub = _productService.getAvailableProductsStream().listen(
        (products) {
          _allProducts = products;
          notifyListeners();
        },
        onError: (e) {
          debugPrint('ProductProvider: Product stream error: $e');
        },
      );
    } catch (e) {
      debugPrint('ProductProvider: Global init error: $e');
      _errorMessage = 'Failed to load home data. Please try again.';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _loadFeaturedProducts() async {
    _featuredProducts = await _productService.getFeaturedProducts();
    notifyListeners();
  }

  Future<void> _loadBestSellers() async {
    _bestSellers = await _productService.getBestSellers();
    notifyListeners();
  }

  Future<void> _loadNewArrivals() async {
    _newArrivals = await _productService.getNewArrivals();
    notifyListeners();
  }

  // ── Select category ────────────────────────────────────────────────────────
  void selectCategory(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();

    if (categoryId == null) {
      _categoryProductsSub?.cancel();
      _categoryProducts = [];
      return;
    }

    _categoryProductsSub?.cancel();
    _categoryProductsSub = _productService
        .getProductsByCategoryStream(categoryId)
        .listen((products) {
      _categoryProducts = products;
      notifyListeners();
    });
  }

  // ── Search ─────────────────────────────────────────────────────────────────
  Future<void> searchProducts(String query) async {
    _searchQuery = query;

    if (query.trim().isEmpty) {
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    _searchResults = await _productService.searchProducts(query);
    _isSearching = false;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    _isSearching = false;
    notifyListeners();
  }

  // ── Favorites ──────────────────────────────────────────────────────────────
  Future<void> loadFavorites(List<String> favoriteIds) async {
    if (favoriteIds.isEmpty) {
      _favoriteProducts = [];
      notifyListeners();
      return;
    }
    _favoriteProducts =
    await _productService.getFavoriteProducts(favoriteIds);
    notifyListeners();
  }

  Future<void> toggleFavorite({
    required String userId,
    required String productId,
    required bool isCurrentlyFavorite,
  }) async {
    await _productService.toggleFavorite(
      userId: userId,
      productId: productId,
      isCurrentlyFavorite: isCurrentlyFavorite,
    );
  }

  // ── Baker: all products ────────────────────────────────────────────────────
  void initBakerProducts() {
    _allProductsSub?.cancel();
    _allProductsSub =
        _productService.getAllProductsForBakerStream().listen((products) {
          _allProducts = products;
          notifyListeners();
        });
  }

  // ── Baker: add product ─────────────────────────────────────────────────────
  Future<bool> addProduct(ProductModel product, {List<String>? imagePaths, String? videoPath}) async {
    _setLoading(true);
    _clearError();

    try {
      await _productService.addProduct(product, imagePaths: imagePaths, videoPath: videoPath);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add product.';
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // ── Baker: update product ──────────────────────────────────────────────────
  Future<bool> updateProduct(ProductModel product, {List<String>? newImagePaths, String? newVideoPath}) async {
    _setLoading(true);
    _clearError();

    try {
      await _productService.updateProduct(product, newImagePaths: newImagePaths, newVideoPath: newVideoPath);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update product.';
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // ── Baker: toggle availability ─────────────────────────────────────────────
  Future<void> toggleProductAvailability({
    required String productId,
    required bool isAvailable,
  }) async {
    await _productService.toggleProductAvailability(
      productId: productId,
      isAvailable: isAvailable,
    );
  }

  // ── Baker: delete product ──────────────────────────────────────────────────
  Future<bool> deleteProduct(String productId) async {
    try {
      await _productService.deleteProduct(productId);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete product.';
      notifyListeners();
      return false;
    }
  }

  // ── Baker settings ─────────────────────────────────────────────────────────
  Stream<DocumentSnapshot> getBakerSettingsStream() {
    return _productService.getBakerSettingsStream();
  }

  Future<void> updateBakerSettings(Map<String, dynamic> settings) async {
    await _productService.updateBakerSettings(settings);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _allProductsSub?.cancel();
    _categoriesSub?.cancel();
    _categoryProductsSub?.cancel();
    super.dispose();
  }
}