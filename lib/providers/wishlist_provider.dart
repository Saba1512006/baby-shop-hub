import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/product.dart';

class WishlistProvider extends ChangeNotifier {
  final List<String> _wishlistIds = [];
  List<Product> _wishlistProducts = [];

  List<Product> get wishlistProducts => _wishlistProducts;

  bool isInWishlist(String productId) {
    return _wishlistIds.contains(productId);
  }

  Future<void> fetchWishlist(String userId) async {
    if (userId.isEmpty) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .get();

      _wishlistIds.clear();
      _wishlistIds.addAll(snapshot.docs.map((doc) => doc.id));

      if (_wishlistIds.isNotEmpty) {
        // Fetch actual product details
        // Note: In a real large app, you might want to paginate this or store mini-product details in wishlist
        // For now, fetching by IDs is fine for reasonable wishlist sizes.
        // Firestore 'where in' is limited to 10 items, so we might need to loop or fetch all products and filter (inefficient)
        // OR fetch individually. Let's fetch individually for now as it's simplest for < 30 items.
        
        List<Product> loadedProducts = [];
        for (String id in _wishlistIds) {
          final doc = await FirebaseFirestore.instance.collection('products').doc(id).get();
          if (doc.exists) {
            loadedProducts.add(Product.fromFirestore(doc));
          }
        }
        _wishlistProducts = loadedProducts;
      } else {
        _wishlistProducts = [];
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error fetching wishlist: $e");
    }
  }

  Future<bool> toggleWishlist(String userId, Product product) async {
    if (userId.isEmpty) return false;

    final isAdded = _wishlistIds.contains(product.id);
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('wishlist')
        .doc(product.id);

    try {
      if (isAdded) {
        // Remove
        await ref.delete();
        _wishlistIds.remove(product.id);
        _wishlistProducts.removeWhere((p) => p.id == product.id);
        notifyListeners();
        return false; // Removed
      } else {
        // Add
        await ref.set({
          'addedAt': FieldValue.serverTimestamp(),
          'productId': product.id,
        });
        _wishlistIds.add(product.id);
        _wishlistProducts.add(product);
        notifyListeners();
        return true; // Added
      }
    } catch (e) {
      debugPrint("Error toggling wishlist: $e");
      return isAdded; // Return original state on error (no change effectively, though UI might be out of sync if we don't handle error well, but good enough for now)
    }
  }

  void clearWishlist() {
    _wishlistIds.clear();
    _wishlistProducts.clear();
    notifyListeners();
  }
}
