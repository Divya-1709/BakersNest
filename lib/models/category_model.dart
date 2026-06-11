// =============================================================================
// CATEGORY MODEL
// Collection: categories/{categoryId}
// Used by: home screen filter chips, product form dropdown, baker menu
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryModel {
  final String id;
  final String name; // e.g. 'Cakes', 'Cookies', 'Breads', 'Cupcakes'
  final String iconEmoji; // e.g. '🎂'
  final String? imageUrl; // optional banner image for category page
  final int sortOrder; // controls display order on home screen
  final bool isActive;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.iconEmoji,
    this.imageUrl,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map, String id) {
    return CategoryModel(
      id: id,
      name: map['name'] ?? '',
      iconEmoji: map['iconEmoji'] ?? '🍰',
      imageUrl: map['imageUrl'],
      sortOrder: map['sortOrder'] ?? 0,
      isActive: map['isActive'] ?? true,
    );
  }

  factory CategoryModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return CategoryModel.fromMap(data, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'iconEmoji': iconEmoji,
      'imageUrl': imageUrl,
      'sortOrder': sortOrder,
      'isActive': isActive,
    };
  }
}