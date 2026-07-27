// lib/screens/product_details_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../helpers/require_login.dart';
import 'login_screen.dart';
import '../widgets/add_review_sheet.dart';
import 'checkout_screen.dart';
import '../services/review_service.dart';
import 'package:flutter/foundation.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Product p;
  Offset _mousePos = Offset.zero;
  bool _hoveringImage = false;
  Size _imageSize = Size.zero;

  String categoryName = '';
  String brand = '';
  String material = '';
  String delivery = '3–5 Days';
  String returnPolicy = '7-Day Replacement';

  @override
  void initState() {
    super.initState();
    p = widget.product;
    _loadAuxiliaryData();
  }

  bool showFullDescription = false;

  Future<void> _loadAuxiliaryData() async {
    try {
      if (p.categoryId.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('categories')
            .doc(p.categoryId)
            .get();

        if (doc.exists) {
          categoryName = (doc.data()?['name'] ?? '').toString();
        }
      }
    } catch (_) {}

    _extractFromDescription(p.description);
    if (mounted) setState(() {});
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      barrierDismissible: true, // tap outside to close
      builder: (_) {
        return Stack(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                color: Colors.black.withOpacity(0.9),
                alignment: Alignment.center,
                child: InteractiveViewer(
                  child: Image.network(imageUrl, fit: BoxFit.contain),
                ),
              ),
            ),

            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        );
      },
    );
  }

  void _extractFromDescription(String text) {
    String extract(List<String> keys) {
      for (final key in keys) {
        try {
          final reg = RegExp(
            r'^\s*' + RegExp.escape(key) + r'\s*[:\-]\s*(.+)\s*$',
            caseSensitive: false,
            multiLine: true,
          );
          final m = reg.firstMatch(text);
          if (m != null) return m.group(1)!.trim();
        } catch (_) {}
      }
      return '';
    }

    final b = extract(['Brand', 'Brand Information', 'Brand Name']);
    final m = extract(['Material', 'Product Material', 'MATERIAL']);
    final d = extract(['Delivery']);
    final r = extract(['Return', 'Return Policy']);

    if (b.isNotEmpty) brand = b;
    if (m.isNotEmpty) material = m;
    if (d.isNotEmpty) delivery = d;
    if (r.isNotEmpty) returnPolicy = r;
  }

  Future<void> _refreshProduct() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('products')
          .doc(p.id)
          .get();

      if (doc.exists) {
        setState(() => p = Product.fromFirestore(doc));

        _extractFromDescription(p.description);

        if (p.categoryId.isNotEmpty) {
          try {
            final c = await FirebaseFirestore.instance
                .collection('categories')
                .doc(p.categoryId)
                .get();
            if (c.exists) categoryName = c.data()?['name'] ?? '';
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _recalcProductRating() async {
    final productRef = FirebaseFirestore.instance
        .collection('products')
        .doc(p.id);

    final allReviews = await productRef.collection('reviews').get();

    if (allReviews.docs.isEmpty) {
      await productRef.update({"averageRating": 0.0, "totalReviews": 0});
      return;
    }

    double sum = 0;
    for (final d in allReviews.docs) {
      sum += (d.data()['rating'] ?? 0).toDouble();
    }

    await productRef.update({
      "averageRating": sum / allReviews.docs.length,
      "totalReviews": allReviews.docs.length,
    });
  }

  // _showAddOrEditReview removed in favor of AddReviewSheet

  Future<void> _deleteReview(String reviewId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Review"),
        content: const Text("Are you sure you want to delete your review?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (result == true) {
      await ReviewService.deleteReview(productId: p.id, userId: reviewId);
      await ReviewService.updateProductRating(p.id);
      await _refreshProduct();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Review deleted successfully"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildLeftImage(double w, double h) {
    final isZoomEnabled = kIsWeb || MediaQuery.of(context).size.width >= 900;

    // radius/size for zoom preview
    const double zoomBoxSize = 220;

    return MouseRegion(
      onEnter: (_) {
        if (!isZoomEnabled) return;
        setState(() => _hoveringImage = true);
      },
      onExit: (_) {
        if (!isZoomEnabled) return;
        setState(() {
          _hoveringImage = false;
          _mousePos = Offset.zero;
        });
      },
      onHover: (event) {
        if (!isZoomEnabled) return;
        // keep the local mouse position within this image box
        // event.localPosition is relative to the MouseRegion child,
        // but to ensure we have the right size set _imageSize below.
        setState(() => _mousePos = event.localPosition);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // actual image box size on screen
          final imgW = constraints.maxWidth;
          final imgH = h; // we pass fixed h parameter; keep consistent
          _imageSize = Size(imgW, imgH);

          return Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  p.imageUrl,
                  width: imgW,
                  height: imgH,
                  fit: BoxFit.cover,
                ),
              ),

              // Show zoom box only when hovering and we have a positive size
              if (_hoveringImage &&
                  _imageSize.width > 0 &&
                  _imageSize.height > 0)
                // Position the zoom box to the right of cursor if possible,
                // otherwise show to the left, and clamp top/bottom.
                Builder(
                  builder: (ctx) {
                    // normalized alignment for DecorationImage (-1..1)
                    final nx = (_imageSize.width == 0)
                        ? 0.0
                        : ((_mousePos.dx / _imageSize.width) * 2 - 1);
                    final ny = (_imageSize.height == 0)
                        ? 0.0
                        : ((_mousePos.dy / _imageSize.height) * 2 - 1);

                    // clamp
                    final alignX = nx.clamp(-1.0, 1.0);
                    final alignY = ny.clamp(-1.0, 1.0);

                    // where to show zoom box on screen relative to image top-left
                    // prefer to the right of mouse; if there isn't enough room, show to left.
                    final global = (context.findRenderObject() as RenderBox)
                        .localToGlobal(Offset.zero);
                    final screenWidth = MediaQuery.of(context).size.width;
                    final spaceRight = screenWidth - (global.dx + _mousePos.dx);
                    final showLeft = spaceRight < (zoomBoxSize + 16);

                    double left = _mousePos.dx + 16; // default right
                    if (showLeft)
                      left = _mousePos.dx - zoomBoxSize - 16; // show left

                    // clamp top so it stays on image area
                    double top = _mousePos.dy - zoomBoxSize / 2;
                    top = top.clamp(
                      -16.0,
                      _imageSize.height - zoomBoxSize + 16.0,
                    );

                    return Positioned(
                      left: left,
                      top: top,
                      child: Material(
                        elevation: 10,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: zoomBoxSize,
                          height: zoomBoxSize,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),

                          child: Stack(
                            children: [
                              Positioned(
                                left: (zoomBoxSize / 2) - (_mousePos.dx * 2.2),
                                top: (zoomBoxSize / 2) - (_mousePos.dy * 2.2),
                                child: Image.network(
                                  p.imageUrl,
                                  width: _imageSize.width * 2.2,
                                  height: _imageSize.height * 2.2,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRightDetails(BuildContext context, double width) {
    final isSoldOut = p.stock <= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p.name,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.star, color: Colors.amber, size: 20),
            const SizedBox(width: 6),
            Text(p.averageRating.toStringAsFixed(1)),
            const SizedBox(width: 8),
            Text(
              "(${p.totalReviews} reviews)",
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          "Rs ${NumberFormat('#,###').format(p.price)}",
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isSoldOut ? "Sold Out" : "In Stock: ${p.stock}",
          style: TextStyle(
            color: isSoldOut ? Colors.red : Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSoldOut
                      ? Colors.grey
                      : const Color(0xFF3A86FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  elevation: 0,
                ),
                onPressed: isSoldOut ? null : _addToCart,
                child: const Text(
                  "Add to Cart",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  elevation: 0,
                ),
                onPressed: isSoldOut ? null : _buyNow,
                child: const Text(
                  "Buy Now",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Dynamic info
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (brand.isNotEmpty) _infoRow("Brand", brand),
              if (categoryName.isNotEmpty) _infoRow("Category", categoryName),
              if (material.isNotEmpty) _infoRow("Material", material),
              _infoRow("Availability", isSoldOut ? "Sold Out" : "In Stock"),
              _infoRow("Delivery", delivery),
              _infoRow("Return Policy", returnPolicy),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Text("$title: ", style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildReviewsList() {
    final uid = context.read<AuthProvider>().appUser?.uid ?? '';

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(p.id)
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return Center(
            child: Column(
              children: [
                Icon(
                  Icons.rate_review_outlined,
                  size: 48,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 8),
                const Text(
                  "No reviews yet. Be the first to review!",
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return Column(
          children: docs.map((d) {
            final r = d.data();
            final rating = (r['rating'] ?? 0).toInt();
            final comment = r['comment'] ?? '';
            final userName = r['userName'] ?? 'User';
            final userId = r['userId'] ?? '';
            final timestamp = r['createdAt'] as Timestamp?;
            final dateStr = timestamp != null
                ? DateFormat('MMM d, yyyy').format(timestamp.toDate())
                : '';

            return Card(
              elevation: 0,
              color: Colors.grey.shade50,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>
                            >(
                              stream: FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(userId)
                                  .snapshots(),
                              builder: (ctx, userSnap) {
                                String? imageUrl;
                                String displayName = userName;

                                if (userSnap.hasData && userSnap.data!.exists) {
                                  final u = userSnap.data!.data();
                                  imageUrl = u?['imageUrl'] ?? "";
                                  displayName = u?['name'] ?? userName;
                                }

                                return GestureDetector(
                                  onTap: () {
                                    final currentUserId =
                                        context
                                            .read<AuthProvider>()
                                            .appUser
                                            ?.uid ??
                                        '';

                                    // Only allow user to view their OWN profile image in fullscreen
                                    if (userId == currentUserId &&
                                        imageUrl != null &&
                                        imageUrl!.isNotEmpty) {
                                      _showFullImage(context, imageUrl!);
                                    }
                                  },
                                  child: CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Colors.blue.shade100,
                                    backgroundImage:
                                        (imageUrl != null &&
                                            imageUrl!.isNotEmpty)
                                        ? NetworkImage(imageUrl!)
                                        : null,
                                    child:
                                        (imageUrl == null || imageUrl!.isEmpty)
                                        ? Text(
                                            displayName[0].toUpperCase(),
                                            style: TextStyle(
                                              color: Colors.blue.shade800,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),

                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  userName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                if (dateStr.isNotEmpty)
                                  Text(
                                    dateStr,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        if (userId == uid &&
                            context.read<AuthProvider>().appUser?.isAdmin !=
                                true)
                          PopupMenuButton(
                            icon: const Icon(
                              Icons.more_vert,
                              size: 20,
                              color: Colors.grey,
                            ),
                            onSelected: (v) async {
                              if (v == 'edit') {
                                final result = await showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => AddReviewSheet(
                                    productId: p.id,
                                    userId: userId,
                                    userName: userName,
                                    parentContext: context,
                                    existingRating: rating,
                                    existingComment: comment,
                                  ),
                                );
                                if (result == true) {
                                  await _refreshProduct();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "Review updated successfully!",
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                }
                              } else if (v == 'delete') {
                                await _deleteReview(d.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          Icons.star_rounded,
                          size: 18,
                          color: i < rating
                              ? Colors.amber
                              : Colors.grey.shade300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(comment, style: const TextStyle(height: 1.4)),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _addToSnack(String msg) async {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _addToCart() async {
    final auth = context.read<AuthProvider>();

    // ADMIN CHECK
    if (auth.appUser != null && auth.appUser!.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Admins cannot add items to the cart"),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // USER LOGIN CHECK REMOVED FOR GUEST CART
    // final ok = await requireLogin(context);
    // if (!ok) return;

    final cart = context.read<CartProvider>();
    final res = cart.addToCart(p);

    if (res == "OUT_OF_STOCK") {
      _addToSnack("Product sold out");
    } else if (res == "LIMIT_REACHED") {
      _addToSnack("Reached stock limit");
    } else {
      _addToSnack("${p.name} added to cart");
    }
  }

  Future<void> _buyNow() async {
    final auth = context.read<AuthProvider>();

    // ADMIN CHECK
    // ADMIN CHECK
    if (auth.appUser != null && auth.appUser!.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Admins cannot place orders"),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (auth.firebaseUser == null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    if (p.stock <= 0) {
      _addToSnack("Product sold out");
      return;
    }

    final items = [
      {
        "id": p.id,
        "name": p.name,
        "qty": 1,
        "price": p.price,
        "imageUrl": p.imageUrl,
      },
    ];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          items: List<Map<String, dynamic>>.from(items),
          total: p.price,
          shouldClearCart: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    final imgHeight = isWide ? 520.0 : 260.0;
    final rightWidth = isWide
        ? MediaQuery.of(context).size.width * 0.46
        : double.infinity;

    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          Consumer<WishlistProvider>(
            builder: (context, wishlist, _) {
              final isWishlisted = wishlist.isInWishlist(p.id);
              return IconButton(
                icon: Icon(
                  isWishlisted ? Icons.favorite : Icons.favorite_border,
                  color: isWishlisted ? Colors.red : null,
                ),
                onPressed: () async {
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
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final added = await wishlist.toggleWishlist(user.uid, p);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added ? "Added to wishlist" : "Removed from wishlist",
                        ),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProduct,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _buildLeftImage(double.infinity, imgHeight),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 6,
                    child: _buildRightDetails(context, rightWidth),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLeftImage(double.infinity, imgHeight),
                  const SizedBox(height: 12),
                  _buildRightDetails(context, rightWidth),
                ],
              ),

            const SizedBox(height: 22),

            const Text(
              "Description",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),

            // PREMIUM DESCRIPTION BOX
            // DESCRIPTION WITH READ MORE
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 6),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!showFullDescription)
                    ClipRect(
                      child: Align(
                        alignment: Alignment.topLeft,
                        heightFactor:
                            0.25, // Show only first 25% (around 4–5 lines)
                        child: Html(
                          data: p.description.replaceAll('\n', '<br>'),
                          style: {
                            "body": Style(
                              fontSize: FontSize(15),
                              lineHeight: LineHeight.number(1.55),
                              color: Colors.black87,
                            ),
                          },
                        ),
                      ),
                    ),

                  if (showFullDescription)
                    Html(
                      data: p.description.replaceAll('\n', '<br>'),
                      style: {
                        "body": Style(
                          fontSize: FontSize(15),
                          lineHeight: LineHeight.number(1.55),
                          color: Colors.black87,
                        ),
                      },
                    ),

                  const SizedBox(height: 8),

                  GestureDetector(
                    onTap: () {
                      setState(() {
                        showFullDescription = !showFullDescription;
                      });
                    },
                    child: Text(
                      showFullDescription ? "Read Less" : "Read More",
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Reviews",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          p.averageRating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.star_rounded,
                          color: Colors.amber,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "(${p.totalReviews})",
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffdbeafe),
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                  onPressed: () async {
                    final auth = context.read<AuthProvider>().appUser;

                    if (auth != null && auth.isAdmin == true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Admins cannot add product reviews."),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    if (auth == null) {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                      return;
                    }

                    final userReview = await FirebaseFirestore.instance
                        .collection('products')
                        .doc(p.id)
                        .collection('reviews')
                        .doc(auth.uid)
                        .get();

                    if (userReview.exists) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "You’ve already reviewed this product. Use the menu to edit or delete your review.",
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    } else {
                      final result = await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => AddReviewSheet(
                          productId: p.id,
                          userId: auth.uid,
                          userName: auth.name,
                          parentContext: context,
                        ),
                      );

                      if (result == true) {
                        await _refreshProduct();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Review submitted successfully!"),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                    }
                  },
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text("Write Review"),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildReviewsList(),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
