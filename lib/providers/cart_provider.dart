import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product.dart';

class CartItem {
  final Product product;
  int qty;

  CartItem({required this.product, this.qty = 1});

  Map<String, dynamic> toMap() {
    return {
      'product': product.toJson(), // Use toJson for ID + String Date
      'qty': qty,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(map['product']), // Ensure Product has fromMap
      qty: map['qty'],
    );
  }
}

class CartProvider extends ChangeNotifier {
  static const int MAX_ITEM_QTY = 5;

  List<CartItem> _items = [];
  List<CartItem> get items => _items;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  double get total {
    double sum = 0;
    for (var item in _items) {
      sum += item.product.price * item.qty;
    }
    return sum;
  }

  // --------------------------------------------------------
  // LOAD CART (Auto-detect Guest vs User)
  // --------------------------------------------------------
  Future<void> loadCart(String? uid) async {
    _isLoading = true;
    notifyListeners();

    if (uid != null) {
      // LOAD FROM FIRESTORE
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('cart')
            .doc('user_cart')
            .get();

        if (doc.exists) {
          final data = doc.data();
          if (data != null && data['items'] != null) {
            final List<dynamic> list = data['items'];
            _items = list.map((x) => CartItem.fromMap(x)).toList();
          }
        }
      } catch (e) {
        debugPrint("Error loading firestore cart: $e");
      }
    } else {
      // LOAD FROM LOCAL STORAGE
      final prefs = await SharedPreferences.getInstance();
      final String? cartJson = prefs.getString('guest_cart');
      if (cartJson != null) {
        final List<dynamic> list = jsonDecode(cartJson);
        _items = list.map((x) => CartItem.fromMap(x)).toList();
      } else {
        _items = []; // CRITICAL: Clear items if no guest cart found (e.g. logout)
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  // --------------------------------------------------------
  // SAVE CART (Auto-detect Guest vs User)
  // --------------------------------------------------------
  Future<void> saveCart() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      // SAVE TO FIRESTORE
      try {
        final itemsMap = _items.map((i) => i.toMap()).toList();
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc('user_cart')
            .set({'items': itemsMap});
      } catch (e) {
        debugPrint("Error saving firestore cart: $e");
      }
    } else {
      // SAVE TO LOCAL STORAGE
      final prefs = await SharedPreferences.getInstance();
      final itemsMap = _items.map((i) => i.toMap()).toList();
      await prefs.setString('guest_cart', jsonEncode(itemsMap));
    }
  }

  // --------------------------------------------------------
  // MERGE CART (Guest -> User)
  // --------------------------------------------------------
  Future<void> mergeCart(String uid) async {
    // 1. Load Local Cart
    final prefs = await SharedPreferences.getInstance();
    final String? cartJson = prefs.getString('guest_cart');
    
    List<CartItem> localItems = [];
    if (cartJson != null) {
      final List<dynamic> list = jsonDecode(cartJson);
      localItems = list.map((x) => CartItem.fromMap(x)).toList();
    }

    if (localItems.isEmpty) {
      // Nothing to merge, just load remote
      await loadCart(uid);
      return;
    }

    // 2. Load Remote Cart
    await loadCart(uid); // _items now has remote items

    // 3. Merge Logic
    for (var localItem in localItems) {
      final index = _items.indexWhere((i) => i.product.id == localItem.product.id);
      if (index >= 0) {
        // Product exists, update qty (respect stock & limit)
        int newQty = _items[index].qty + localItem.qty;
        if (newQty > localItem.product.stock) newQty = localItem.product.stock;
        if (newQty > MAX_ITEM_QTY) newQty = MAX_ITEM_QTY; // CLAMP TO LIMIT
        _items[index].qty = newQty;
      } else {
        // New product, add it
        _items.add(localItem);
      }
    }

    // 4. Save Merged Cart to Firestore
    await saveCart();

    // 5. Clear Local Cart
    await prefs.remove('guest_cart');
    notifyListeners();
  }

  // --------------------------------------------------------
  // CART ACTIONS
  // --------------------------------------------------------

  String addToCart(Product p) {
    if (p.stock <= 0) return "OUT_OF_STOCK";

    final index = _items.indexWhere((i) => i.product.id == p.id);

    if (index >= 0) {
      if (_items[index].qty < p.stock && _items[index].qty < MAX_ITEM_QTY) {
        _items[index].qty++;
      } else {
        return "LIMIT_REACHED";
      }
    } else {
      _items.add(CartItem(product: p));
    }

    notifyListeners();
    saveCart(); // Persist
    return "ADDED";
  }

  void removeFromCart(Product p) {
    _items.removeWhere((i) => i.product.id == p.id);
    notifyListeners();
    saveCart(); // Persist
  }

  void incrementQty(Product p) {
    final index = _items.indexWhere((i) => i.product.id == p.id);
    if (index >= 0) {
      if (_items[index].qty < p.stock && _items[index].qty < MAX_ITEM_QTY) {
        _items[index].qty++;
        notifyListeners();
        saveCart(); // Persist
      }
    }
  }

  void decrementQty(Product p) {
    final index = _items.indexWhere((i) => i.product.id == p.id);
    if (index >= 0) {
      if (_items[index].qty > 1) {
        _items[index].qty--;
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
      saveCart(); // Persist
    }
  }

  Future<void> clearCart() async {
    _items.clear();
    notifyListeners();
    
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .doc('user_cart')
          .delete();
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('guest_cart');
    }
  }

  Future<void> removeItems(List<String> productIds) async {
    _items.removeWhere((item) => productIds.contains(item.product.id));
    notifyListeners();
    await saveCart();
  }
}
