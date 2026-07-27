// lib/screens/home_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:carousel_slider/carousel_slider.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import '../providers/cart_provider.dart';
import '../helpers/require_login.dart';

import 'product_details_screen.dart';
import 'products_screen.dart';
import 'admin/admin_dashboard.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'explore_screen.dart';
import '../widgets/filter_drawer.dart';
import '../widgets/common_search_bar.dart';
import '../widgets/sliver_search_delegate.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Color primary = const Color(0xFF3A86FF);
  int selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // -----------------------------
  // FIRESTORE STREAMS
  // -----------------------------
  Stream<List<Product>> getFeatured() {
    return FirebaseFirestore.instance
        .collection('products')
        .where('featured', isEqualTo: true)
        .snapshots()
        .map((s) {
          final list = s.docs.map((d) => Product.fromFirestore(d)).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  // -----------------------------
  // SEARCH BAR
  // -----------------------------

  Widget _adminPreviewBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.orange.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility, color: Colors.orange),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "Store Preview Mode (Admin)\nYou can view the store but cannot purchase.",
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------
  // HERO BANNER (carousel wrapper)
  // -----------------------------
  Widget _buildCarousel() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('home_banners')
          .orderBy('order')
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData)
          return const SizedBox(
            height: 260,
            child: Center(child: CircularProgressIndicator()),
          );
        final docs = snap.data!.docs;

        if (docs.isEmpty) {
          final isAdmin = context.read<AuthProvider>().isAdmin;
          if (isAdmin) {
            return Container(
              height: 220,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminDashboard()),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 40,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "No Banners Configured",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                    Text(
                      "Tap to go to Admin Dashboard",
                      style: TextStyle(fontSize: 12, color: Colors.black45),
                    ),
                  ],
                ),
              ),
            );
          }
          return const SizedBox();
        }

        return CarouselSlider(
          options: CarouselOptions(
            height: MediaQuery.of(context).size.width < 700 ? 150 : 300,
            viewportFraction: 1.0,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 6),
            enlargeCenterPage: false,
            autoPlayCurve: Curves.fastOutSlowIn,
            enableInfiniteScroll: true,
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
          ),
          items: docs.map((d) {
            final data = d.data() as Map<String, dynamic>;
            return GestureDetector(
              onTap: () => _handleBannerTap(data['action']),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(0),
                  image: DecorationImage(
                    image: NetworkImage(data['image']),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  void _handleBannerTap(Map? action) {
    if (action == null) return;
    final type = action['type'];
    final id = action['id'] ?? '';
    final name = action['name'] ?? '';
    final q = action['q'] ?? '';

    if (type == 'search') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductsScreen(title: "Search: $q", searchQuery: q),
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

  // -----------------------------
  // FEATURED SECTION
  // -----------------------------
  Widget _buildFeaturedSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .where('featured', isEqualTo: true)
          .limit(12)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox();
        final docs = snap.data!.docs;
        if (docs.isEmpty) return const SizedBox();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                "Featured Products",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                childAspectRatio: MediaQuery.of(context).size.width < 500
                    ? 0.55
                    : 0.60,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),

              itemBuilder: (_, i) {
                return ProductCard(p: Product.fromFirestore(docs[i]));
              },
            ),
          ],
        );
      },
    );
  }

  // -----------------------------
  // CATEGORY SECTIONS
  // -----------------------------
  Widget _buildCategorySections() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('categories')
          .orderBy('name')
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox();
        final docs = snap.data!.docs;

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            return _CategoryProductSection(
              categoryId: docs[i].id,
              categoryName: data['name'] ?? 'Category',
            );
          },
        );
      },
    );
  }

  // -----------------------------
  // HOME SCREEN BODY
  // -----------------------------
  Widget buildHome() {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;

    return Scaffold(
      key: _scaffoldKey,
      drawer: const FilterDrawer(),
      backgroundColor: const Color(0xFFF7FAFF),
      body: CustomScrollView(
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
                                color: Colors.blue.withOpacity(0.28), // softer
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

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                // CAROUSEL
                _buildCarousel(),
                const SizedBox(height: 24),

                // FEATURED PRODUCTS
                _buildFeaturedSection(),
                const SizedBox(height: 24),

                // CATEGORY SECTIONS
                _buildCategorySections(),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------
  // MAIN BUILD
  // -----------------------------
  late final tabs = [
    const SizedBox(),
    const ExploreScreen(),
    const CartScreen(showBackButton: false),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;

    return Scaffold(
      body: selectedIndex == 0 ? buildHome() : tabs[selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: NavigationBar(
            height: 56,
            backgroundColor: Colors.white,
            indicatorColor: primary.withOpacity(0.1),
            selectedIndex: selectedIndex > 1 && isAdmin ? 0 : selectedIndex,
            onDestinationSelected: (i) async {
              // Login check removed for guest cart access
              setState(() => selectedIndex = i);
            },
            destinations: isAdmin
                ? const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: "Home",
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore),
                      label: "Explore",
                    ),
                  ]
                : const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: "Home",
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore),
                      label: "Explore",
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.shopping_cart_outlined),
                      selectedIcon: Icon(Icons.shopping_cart),
                      label: "Cart",
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: "Profile",
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------
// Category Product Section Widget
// -----------------------------
class _CategoryProductSection extends StatelessWidget {
  final String categoryId;
  final String categoryName;

  const _CategoryProductSection({
    required this.categoryId,
    required this.categoryName,
  });

  @override
  Widget build(BuildContext context) {
    int limit = 12;
    if (categoryName == 'Baby Gear' || categoryName == 'Toys') {
      limit = 6;
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .where('categoryId', isEqualTo: categoryId)
          .limit(limit)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox();
        final docs = snap.data!.docs;
        if (docs.isEmpty) return const SizedBox();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    categoryName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductsScreen(
                            title: categoryName,
                            categoryId: categoryId,
                          ),
                        ),
                      );
                    },
                    child: const Text("View All"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                childAspectRatio: MediaQuery.of(context).size.width < 500
                    ? 0.55
                    : 0.60,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),

              itemBuilder: (_, i) {
                return ProductCard(p: Product.fromFirestore(docs[i]));
              },
            ),
            const SizedBox(height: 24),
          ],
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
    final isMobile = MediaQuery.of(context).size.width < 500;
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
        width: width ?? 180,
        height: isMobile ? 305 : 270,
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
          children: [
            // TOP IMAGE + WISHLIST + SOLD OUT BADGE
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
                      child: const Center(child: Icon(Icons.broken_image)),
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

                          await wishlist.toggleWishlist(user.uid, p);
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

            // FLEXIBLE CONTENT SECTION
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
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

                    // Price
                    Text(
                      "Rs ${NumberFormat('#,###').format(p.price)}",
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Rating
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

                    const Spacer(),

                    // ADD TO CART BUTTON
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sold ? Colors.grey : primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        onPressed: sold
                            ? null
                            : () {
                                final cart = context.read<CartProvider>();
                                cart.addToCart(p);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Added to Cart"),
                                  ),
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
            ),
          ],
        ),
      ),
    );
  }
}
