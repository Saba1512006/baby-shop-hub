import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math' as math;

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../helpers/require_login.dart';

import 'products_screen.dart';
import 'product_details_screen.dart';
import 'admin/admin_dashboard.dart';
import '../widgets/filter_drawer.dart';
import '../widgets/common_search_bar.dart';
import '../widgets/sliver_search_delegate.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final Color primary = const Color(0xFF3A86FF);
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  PageController? _collectionController;
  int _currentCollectionPage = 0;
  Timer? _carouselTimer;
  double _lastViewportFraction = 0.78;

  @override
  void initState() {
    super.initState();
    // Defer controller initialization to didChangeDependencies where we have access to MediaQuery
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updatePageController();
  }

  void _updatePageController() {
    final width = MediaQuery.of(context).size.width;
    double targetFraction;

    if (width < 800) {
      targetFraction = 0.78;
    } else {
      // For web: aim for card width of ~350px
      // But ensure it doesn't get too small or too large
      targetFraction = (400.0 / width).clamp(0.15, 0.5); 
      // 400px gives a nice "multiple cards" feel. 
      // If width is 1920, 400/1920 = ~0.2 (5 cards)
      // If width is 1000, 400/1000 = 0.4 (2.5 cards)
    }

    // Only recreate if fraction changes significantly
    if (_collectionController == null ||
        (_lastViewportFraction - targetFraction).abs() > 0.01) {
      if (_collectionController != null) {
        _collectionController!.dispose();
      }
      _collectionController = PageController(
        viewportFraction: targetFraction,
        initialPage: _currentCollectionPage,
      );
      _lastViewportFraction = targetFraction;
      setState(() {}); // Ensure rebuild with new controller
    }
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _collectionController?.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: const FilterDrawer(),
      backgroundColor: const Color(0xFFF7FAFF),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            FirebaseFirestore.instance.collection('products').get(),
            FirebaseFirestore.instance.collection('brands').get(),
            FirebaseFirestore.instance.collection('top_collections').get(),
          ]);
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.white,
              floating: true,
              pinned: false,
              snap: true,
              toolbarHeight: 75, // Increased height
              automaticallyImplyLeading: false,
              title: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: SizedBox(
                    height: 85, // Slightly smaller than toolbarHeight
                    child: Image.asset(
                      "assets/logo.png",
                      fit: BoxFit.contain,
                      errorBuilder: (c, e, s) => const SizedBox(),
                    ),
                  ),
                ),
              ),
              actions: [
                Consumer<AuthProvider>(
                  builder: (context, auth, __) {
                    if (!auth.isAdmin) return const SizedBox();

                    return Padding(
                      padding: const EdgeInsets.only(right: 12),

                      child: TweenAnimationBuilder(
                        tween: Tween<double>(begin: 1.0, end: 1.1),
                        duration: const Duration(milliseconds: 950),
                        curve: Curves.easeInOut,

                        builder: (context, scale, child) {
                          return Transform.scale(scale: scale, child: child);
                        },

                        onEnd: () {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (context.mounted) setState(() {});
                          });
                        },

                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminDashboard(),
                              ),
                            );
                          },

                          child: Container(
                            padding: const EdgeInsets.all(8),

                            decoration: BoxDecoration(
                              shape: BoxShape.circle,

                              // MUCH CLEANER & MORE PREMIUM GLOW
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blue.withOpacity(
                                    0.28,
                                  ), // softer
                                  blurRadius: 26, // wider glow
                                  spreadRadius: 1.5,
                                  offset: const Offset(0, 0),
                                ),
                                BoxShadow(
                                  color: Colors.blue.withOpacity(
                                    0.12,
                                  ), // subtle inner glow
                                  blurRadius: 6,
                                  spreadRadius: -1,
                                  offset: const Offset(0, 0),
                                ),
                              ],
                            ),

                            child: const Icon(
                              Icons.admin_panel_settings,
                              size: 26,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),

            // SEARCH BAR
            SliverPersistentHeader(
              pinned: true,
              delegate: SliverSearchDelegate(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: CommonSearchBar(
                    onFilterTap: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(child: SizedBox(height: 20)),

            // TOP COLLECTIONS
            SliverToBoxAdapter(child: _sectionTitle("Collections")),
            SliverToBoxAdapter(
              child: SizedBox(height: 155, child: _topCollections()),
            ),

            // TRENDING PRODUCTS
            SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(
              child: _sectionTitle(
                "Trending Products",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProductsScreen(
                        title: "Trending Products",
                        isTrending: true,
                      ),
                    ),
                  );
                },
              ),
            ),
            _trendingGrid(),

            // BRANDS SECTION
            SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(child: _sectionTitle("Shop by Brands")),
            _brandSections(),

            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }

  // ----------------- SEARCH BAR -----------------

  // ----------------- SECTION TITLE -----------------
  Widget _sectionTitle(String t, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (onTap != null)
            GestureDetector(
              onTap: onTap,
              child: const Text(
                "View All",
                style: TextStyle(
                  color: Color(0xFF3A86FF),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ----------------- TOP COLLECTIONS -----------------
  
 Widget _topCollections() {
  return StreamBuilder<QuerySnapshot>(
    stream: FirebaseFirestore.instance
        .collection('top_collections')
        .orderBy('order')
        .snapshots(),
    builder: (c, s) {
      if (!s.hasData) return Center(child: CircularProgressIndicator());
      if (_collectionController == null) return const SizedBox();
      final docs = s.data!.docs;
      final total = docs.length;
      if (total == 0) return const SizedBox();

      // Start carousel timer (safe: cancel previous)
      _carouselTimer?.cancel();
      _carouselTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!_collectionController!.hasClients) return;
        final next = (_collectionController!.page ?? _collectionController!.initialPage) + 1;
        final target = next >= total ? 0 : next.toInt();
        _collectionController!.animateToPage(
          target,
          duration: const Duration(milliseconds: 380), // smoother
          curve: Curves.fastOutSlowIn,                  // better curve
        );
      });

      return PageView.builder(
        controller: _collectionController!,
        itemCount: total,
onPageChanged: (idx) {
  setState(() => _currentCollectionPage = idx);

  // Stop auto-slide when the user swipes manually
  _carouselTimer?.cancel();

  // Restart auto-slide after 3 seconds
  _carouselTimer = Timer(const Duration(seconds: 3), () {
    if (_collectionController!.hasClients) {
      final next = idx + 1 >= total ? 0 : idx + 1;

      _collectionController!.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.fastOutSlowIn,
      );
    }
  });
},
        itemBuilder: (_, i) {
          final d = docs[i].data() as Map<String, dynamic>;
          final action = d['action'] ?? {};

          return AnimatedBuilder(
            animation: _collectionController!,
            builder: (context, child) {
              // compute scale based on page position
              double page = 0.0;
              try {
                page = _collectionController!.hasClients && _collectionController!.page != null
                    ? _collectionController!.page!
                    : _collectionController!.initialPage.toDouble();
              } catch (_) {
                page = _collectionController!.initialPage.toDouble();
              }
              final difference = (page - i).abs();
              // clamp scale between 0.88 and 1.0
              final scale = (1 - (difference * 0.12)).clamp(0.88, 1.0);

              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: GestureDetector(
              onTap: () => _openAction(action),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  image: DecorationImage(
                    image: NetworkImage(d['image'] ?? ''),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.12), // lighter dark overlay
                      BlendMode.darken,
                    ),
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      d['title'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(blurRadius: 8, color: Colors.black45, offset: Offset(1, 2)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}



  void _openAction(Map a) {
    final type = a['type'];
    final id = a['id'] ?? '';
    final name = a['name'] ?? '';
    final q = a['q'] ?? '';

    if (type == 'search') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductsScreen(title: "Search", searchQuery: q),
        ),
      );
    } else if (type == 'category') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductsScreen(title: name, categoryId: id),
        ),
      );
    } else if (type == 'brand') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductsScreen(title: name, brandId: id),
        ),
      );
    }
  }

  // ----------------- TRENDING PRODUCTS GRID -----------------
  Widget _trendingGrid() {
    final isMobile = MediaQuery.of(context).size.width < 500;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .where('trending', isEqualTo: true)
          .limit(12)
          .snapshots(),
      builder: (c, s) {
        if (!s.hasData) {
          return SliverToBoxAdapter(
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final docs = s.data!.docs;

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate((_, i) {
              return ProductCard(p: Product.fromFirestore(docs[i]));
            }, childCount: docs.length),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: isMobile ? 0.55 : 0.60,
            ),
          ),
        );
      },
    );
  }

  // ----------------- BRAND SECTIONS -----------------
  Widget _brandSections() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('brands')
          .orderBy('name')
          .snapshots(),
      builder: (c, s) {
        if (!s.hasData) return const SliverToBoxAdapter(child: SizedBox());

        final docs = s.data!.docs;

        return SliverList(
          delegate: SliverChildBuilderDelegate((_, i) {
            final d = docs[i].data() as Map<String, dynamic>;
            return _BrandSection(
              brandId: docs[i].id,
              brandName: d['name'],
              brandLogo: d['imageUrl'],
            );
          }, childCount: docs.length),
        );
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product p;
  final double? width;
  const ProductCard({super.key, required this.p, this.width});

  @override
  Widget build(BuildContext context) {
    final sold = p.stock == 0;
    final primary = const Color(0xFF3A86FF);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: p)),
        );
      },
      child: Container(
        width: width,
        height: MediaQuery.of(context).size.width < 500 ? 305 : 270,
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
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,

          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: Image.network(
                    p.imageUrl,
                    height: 150, // Reduced from 160
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Container(
                      height: 150,
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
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
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Consumer<WishlistProvider>(
                    builder: (context, wishlist, _) {
                      final isWishlisted = wishlist.isInWishlist(p.id);
                      return GestureDetector(
                        onTap: () async {
                          final auth = context.read<AuthProvider>();
                          final user = auth.appUser;
                          if (user == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Please login to use wishlist"),
                              ),
                            );
                            return;
                          }
                          if (user.isAdmin) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Admins cannot use wishlist"),
                              ),
                            );
                            return;
                          }
                          final added = await wishlist.toggleWishlist(
                            user.uid,
                            p,
                          );
                          if (context.mounted) {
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
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isWishlisted ? Colors.red : Colors.grey,
                            size: 18,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                    "Rs ${NumberFormat('#,###').format(p.price)}",
                    style: TextStyle(
                      color: primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        "${p.averageRating.toStringAsFixed(1)} (${p.totalReviews})",
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  /// BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: sold ? Colors.grey : primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 0,
                      ),
                      onPressed: sold
                          ? null
                          : () {
                              final cart = context.read<CartProvider>();
                              final res = cart.addToCart(p);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Added to Cart")),
                              );
                            },
                      child: Text(
                        sold ? "No Stock" : "Add to Cart",
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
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

// ---------------- BRAND SECTION ----------------
class _BrandSection extends StatelessWidget {
  final String brandId;
  final String brandName;
  final String? brandLogo;

  const _BrandSection({
    required this.brandId,
    required this.brandName,
    this.brandLogo,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 500;

    int limit = 12;
    final brandsLimit6 = [
      "Bambino Mio",
      "Bloom Baby",
      "Chicco",
      "Dalin",
      "Johnsons",
      "Johnson's",
      "Johnson & Johnson",
      "Nexton",
      "Pampers",
      "Pigeon Natural Botanical",
      "Tommee Tippee"
    ];
    if (brandsLimit6.contains(brandName)) {
      limit = 6;
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .where('brandId', isEqualTo: brandId)
          .limit(limit)
          .snapshots(),
      builder: (c, s) {
        if (!s.hasData) return const SizedBox();
        final docs = s.data!.docs;
        if (docs.isEmpty) return const SizedBox();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white,
                    backgroundImage: brandLogo != null
                        ? NetworkImage(brandLogo!)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    brandName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductsScreen(
                            title: brandName,
                            brandId: brandId,
                          ),
                        ),
                      );
                    },
                    child: const Text("View All"),
                  ),
                ],
              ),
            ),
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),

              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                childAspectRatio: isMobile ? 0.55 : 0.60,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),

              itemCount: docs.length,
              itemBuilder: (_, i) {
                return ProductCard(p: Product.fromFirestore(docs[i]));
              },
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}
