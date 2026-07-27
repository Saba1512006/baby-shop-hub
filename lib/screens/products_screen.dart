import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import 'product_details_screen.dart';

class ProductsScreen extends StatefulWidget {
  final String? categoryId;
  final String? brandId;
  final String title;
  final String? searchQuery;
  final bool? isTrending;

  const ProductsScreen({
    super.key,
    this.categoryId,
    this.brandId,
    this.title = "Products",
    this.searchQuery,
    this.isTrending,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late TextEditingController _searchController;
  String _currentQuery = "";
  final Color primary = const Color(0xFF3A86FF);

  @override
  void initState() {
    super.initState();
    _currentQuery = widget.searchQuery ?? "";
    _searchController = TextEditingController(text: _currentQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<List<Product>> getProducts() {
    Query<Map<String, dynamic>> ref =
        FirebaseFirestore.instance.collection("products");

    if (widget.categoryId != null && widget.categoryId!.isNotEmpty) {
      ref = ref.where("categoryId", isEqualTo: widget.categoryId);
    }

    if (widget.brandId != null && widget.brandId!.isNotEmpty) {
      ref = ref.where("brandId", isEqualTo: widget.brandId);
    }

    if (widget.isTrending == true) {
      ref = ref.where("trending", isEqualTo: true);
    }

    return ref.snapshots().map((snap) {
      final list = snap.docs.map((d) => Product.fromFirestore(d)).toList();

      if (_currentQuery.isNotEmpty) {
        final lower = _currentQuery.toLowerCase();
        return list.where((p) => p.name.toLowerCase().contains(lower)).toList();
      }

      return list;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      // TOP SEARCH BAR (same as explore)
      appBar: AppBar(
        toolbarHeight: 70,
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Container(
          margin: const EdgeInsets.only(right: 12, top: 6, bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: Colors.grey.shade200, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          height: 46,
          child: Row(
            children: [
              const Icon(Icons.search, color: Color(0xFF3A86FF), size: 22),
              const SizedBox(width: 12),

              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) =>
                      setState(() => _currentQuery = val.trim()),
                  decoration: const InputDecoration(
                    hintText: "Search for products...",
                    border: InputBorder.none,
                    hintStyle: TextStyle(fontSize: 15),
                  ),
                ),
              ),

              if (_currentQuery.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentQuery = "";
                      _searchController.clear();
                    });
                  },
                  child: const Icon(Icons.close,
                      color: Colors.grey, size: 18),
                ),
            ],
          ),
        ),
      ),

      body: StreamBuilder<List<Product>>(
        stream: getProducts(),
        builder: (_, s) {
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = s.data!;

          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off,
                      size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    "No products found",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              childAspectRatio: MediaQuery.of(context).size.width < 500 ? 0.55 : 0.60,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: items.length,
            itemBuilder: (_, i) {
              return _ExploreStyleCard(p: items[i]);
            },
          );
        },
      ),
    );
  }
}

//
// ✓ EXACT COPY OF EXPLORE SCREEN PRODUCT CARD
//
class _ExploreStyleCard extends StatelessWidget {
  final Product p;
  const _ExploreStyleCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final primary = const Color(0xFF3A86FF);
    final sold = p.stock == 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(product: p),
          ),
        );
      },
      child: Container(
        height: 270,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // IMAGE
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: Image.network(
                    p.imageUrl,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 150,
                      color: Colors.grey.shade200,
                      child:
                          const Center(child: Icon(Icons.broken_image)),
                    ),
                  ),
                ),

                // SOLD OUT
                if (sold)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        "SOLD OUT",
                        style: TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ),

                // WISHLIST ICON
                Positioned(
                  top: 6,
                  right: 6,
                  child: Consumer<WishlistProvider>(
                    builder: (_, wishlist, __) {
                      final isWish = wishlist.isInWishlist(p.id);

                      return GestureDetector(
                        onTap: () async {
                          final auth =
                              context.read<AuthProvider>().appUser;

                          if (auth == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text("Please login to use wishlist"),
                              ),
                            );
                            return;
                          }

                          final added =
                              await wishlist.toggleWishlist(auth.uid, p);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                added
                                    ? "Added to wishlist"
                                    : "Removed from wishlist",
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isWish ? Icons.favorite : Icons.favorite_border,
                            color: isWish ? Colors.red : Colors.grey,
                            size: 18,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            // TEXT + PRICE + BUTTON
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    "Rs ${NumberFormat("#,###").format(p.price)}",
                    style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 16),
                  ),

                  const SizedBox(height: 4),

                  Row(
                    children: [
                      const Icon(Icons.star,
                          size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        "${p.averageRating.toStringAsFixed(1)} (${p.totalReviews})",
                        style: const TextStyle(
                            fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            sold ? Colors.grey : primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding:
                            const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: sold
                          ? null
                          : () {
                              final cart =
                                  context.read<CartProvider>();
                              final res = cart.addToCart(p);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        res == "ADDED"
                                            ? "Added to Cart"
                                            : "Stock limit reached")),
                              );
                            },
                      child: Text(
                        sold ? "No Stock" : "Add to Cart",
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
