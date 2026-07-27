// lib/screens/admin/admin_products_screen.dart

import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;


class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  Map<String, String> categoryNames = {};
  Map<String, String> brandNames = {}; // brandId -> name
  Map<String, int> brandCount = {};
  List<String> brandOrder = [];

  String activeFilter = 'none'; // none, instock, outstock, brand:<id>
  final TextEditingController _searchCtrl = TextEditingController();
  String searchQuery = ""; // Add search query state

  bool loadingMeta = true;

  @override
  void initState() {
    super.initState();
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    final catQs = await FirebaseFirestore.instance
        .collection('categories')
        .get();
    categoryNames = {
      for (var d in catQs.docs) d.id: (d.data()['name'] ?? '') as String,
    };

    final brandQs = await FirebaseFirestore.instance
        .collection('brands')
        .orderBy('name')
        .get();
    brandNames = {
      for (var d in brandQs.docs) d.id: (d.data()['name'] ?? '') as String,
    };
    brandOrder = brandNames.keys.toList();

    if (mounted) setState(() => loadingMeta = false);
  }

  List<Product> _applyFilterTo(List<Product> all) {
    List<Product> filtered = all;

    // 1. Search Filter
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((p) {
        return p.name.toLowerCase().contains(searchQuery.toLowerCase());
      }).toList();
    }

    if (activeFilter == 'none') return filtered;

    if (activeFilter == 'instock') {
      return filtered.where((p) => p.stock > 0).toList();
    }

    if (activeFilter == 'outstock') {
      return filtered.where((p) => p.stock == 0).toList();
    }

    if (activeFilter == 'featuredOnly') {
      return filtered.where((p) => p.featured == true).toList();
    }

    if (activeFilter == 'trending') {
      return filtered.where((p) => p.trending == true).toList();
    }

    if (activeFilter.startsWith('brand:')) {
      final id = activeFilter.split(':')[1];
      return filtered.where((p) => p.brandId == id).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('products')
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Products'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xffdbeafe), // light blue theme
        foregroundColor: Colors.black87,
        icon: const Icon(Icons.add),
        label: const Text(
          "Add Product",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProductForm()),
          );
        },
      ),
      body: Column(
        children: [
          buildFilterBar(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ref.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting || loadingMeta) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allProducts = snap.data!.docs
                    .map((d) => Product.fromFirestore(d))
                    .toList();

                // recompute brand counts
                brandCount.clear();
                for (var p in allProducts) {
                  if (p.brandId != null && p.brandId!.isNotEmpty) {
                    brandCount[p.brandId!] = (brandCount[p.brandId!] ?? 0) + 1;
                    if (!brandNames.containsKey(p.brandId))
                      brandNames[p.brandId!] = 'Unknown';
                    if (!brandOrder.contains(p.brandId)) brandOrder.add(p.brandId!);
                  }
                }

                // ensure brandOrder only contains available brands, keep stable order
                brandOrder = brandOrder
                    .where((id) => (brandCount[id] ?? 0) > 0)
                    .toList();

                final visible = _applyFilterTo(allProducts);

                if (visible.isEmpty) {
                  return const Center(child: Text('No products found'));
                }

                // group by category
                final Map<String, List<Product>> grouped = {};
                for (var p in visible) {
                  grouped.putIfAbsent(p.categoryId, () => []).add(p);
                }

                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: grouped.entries.map((entry) {
                    final catId = entry.key;
                    final catName = categoryNames[catId] ?? 'Unknown Category';
                    final products = entry.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(
                            catName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                        ...products.map((p) => _buildProductTile(context, p)),
                      ],
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilterBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Filter Icon (Clickable)
          InkWell(
            onTap: openFilterDrawer,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.tune_rounded,
                color: Colors.blue,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Search Field
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: "Search products...",
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              onChanged: (v) {
                setState(() => searchQuery = v.trim());
              },
            ),
          ),
          
          if (searchQuery.isNotEmpty)
             IconButton(
               icon: const Icon(Icons.close, color: Colors.grey),
               onPressed: () {
                 _searchCtrl.clear();
                 setState(() => searchQuery = "");
               },
             ),

        ],
      ),
    );
  }

  void openFilterDrawer() {
    showDialog(
      context: context,
      builder: (ctx) {
        return Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: Colors.white,
            elevation: 16,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
            child: Container(
              width: 320,
              height: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 50, 20, 24),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey.shade100),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text(
                          "Filters",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, size: 20),
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "STATUS",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              filterOption("All", "none"),
                              filterOption("In Stock", "instock"),
                              filterOption("Out of Stock", "outstock"),
                              filterOption("Featured", "featuredOnly"),
                              filterOption("Trending", "trending"),
                            ],
                          ),

                          const SizedBox(height: 32),
                          const Divider(height: 1),
                          const SizedBox(height: 32),

                          const Text(
                            "BRANDS",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // All Brands Option
                          InkWell(
                            onTap: () {
                              setState(
                                () => activeFilter = 'none',
                              ); // Or just reset brand part if complex filter
                              Navigator.pop(context);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: !activeFilter.startsWith('brand:')
                                    ? Colors.blue.shade50
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: !activeFilter.startsWith('brand:')
                                      ? Colors.blue.withOpacity(0.3)
                                      : Colors.grey.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.apps,
                                    size: 20,
                                    color: !activeFilter.startsWith('brand:')
                                        ? Colors.blue
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    "All Brands",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: !activeFilter.startsWith('brand:')
                                          ? Colors.blue
                                          : Colors.black87,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (!activeFilter.startsWith('brand:'))
                                    const Icon(
                                      Icons.check_circle,
                                      color: Colors.blue,
                                      size: 18,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Brand List
                          ...brandOrder.map((id) {
                            final name = brandNames[id] ?? "Unknown";
                            final count = brandCount[id] ?? 0;
                            final isSelected = activeFilter == "brand:$id";

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: InkWell(
                                onTap: () {
                                  setState(() => activeFilter = "brand:$id");
                                  Navigator.pop(context);
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.blue.shade50
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.blue.withOpacity(0.3)
                                          : Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.sell_outlined,
                                        size: 20,
                                        color: isSelected
                                            ? Colors.blue
                                            : Colors.grey,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? Colors.blue
                                              : Colors.black87,
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Colors.blue.withOpacity(0.2)
                                              : Colors.grey.shade100,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          "$count",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? Colors.blue
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    ),
                  ),

                  // Footer
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() => activeFilter = "none");
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xffdbeafe,
                          ), // SAME AS Add Product
                          foregroundColor: Colors.black87, // SAME TEXT COLOR
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: const Text(
                          "Reset All Filters",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget filterOption(String title, String key) {
    final isSelected = activeFilter == key;
    return InkWell(
      onTap: () {
        setState(() => activeFilter = key);
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String title, String key, {bool isWhite = false}) {
    final selected = activeFilter == key;
    return ChoiceChip(
      label: Text(title),
      selected: selected,
      selectedColor: Colors.blue,
      backgroundColor: isWhite && !selected
          ? Colors.white
          : Colors.grey.shade100,
      labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
      onSelected: (_) {
        setState(() => activeFilter = key);
      },
    );
  }

  Widget _buildProductTile(BuildContext context, Product p) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 50,
            height: 50,
            child: Image.network(
              p.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (c, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
              errorBuilder: (c, e, st) => Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.image_not_supported),
              ),
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(child: Text(p.name)),
            if (p.featured)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'FEATURED',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            if (p.trending)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.purple,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'TRENDING',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.stock > 0 ? 'In Stock (${p.stock})' : 'Out of Stock',
              style: TextStyle(color: p.stock > 0 ? Colors.green : Colors.red),
            ),
            if (p.brandId != null && p.brandId!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  brandNames[p.brandId] ?? 'Unknown',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            final ref = FirebaseFirestore.instance
                .collection('products')
                .doc(p.id);

            if (value == 'delete') {
              await ref.delete();
              return;
            }

            if (value == 'toggleStock') {
              final doc = await ref.get();
              final data = doc.data() ?? {};
              final currentStock = (data['stock'] ?? 0) as int;
              final prevStock = (data['prevStock'] ?? 0) as int;

              if (currentStock == 0) {
                final restore = (prevStock > 0) ? prevStock : 100;
                await ref.update({
                  'stock': restore,
                  'prevStock': FieldValue.delete(),
                });
              } else {
                await ref.update({'prevStock': currentStock, 'stock': 0});
              }
            }

            if (value == 'featured') {
              await ref.update({'featured': !p.featured});
            }

            if (value == 'trending') {
              await ref.update({'trending': !p.trending});
            }

            if (value == 'edit') {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProductForm(existing: p)),
              );
            }

            if (mounted) setState(() {});
          },
          itemBuilder: (c) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(
              value: 'toggleStock',
              child: Text(p.stock > 0 ? 'Mark Out of Stock' : 'Mark In Stock'),
            ),
            PopupMenuItem(
              value: 'featured',
              child: Text(p.featured ? 'Unfeature' : 'Make Featured'),
            ),
            PopupMenuItem(
              value: 'trending',
              child: Text(p.trending ? 'Untrend' : 'Make Trending'),
            ),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}

// -------------------------
// ProductForm
// -------------------------

class ProductForm extends StatefulWidget {
  final Product? existing;
  const ProductForm({super.key, this.existing});

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController name = TextEditingController();
  final TextEditingController price = TextEditingController();
  final TextEditingController stock = TextEditingController();
  final TextEditingController description = TextEditingController();

  Uint8List? _pickedImageBytes;
  String? _fileName;

  bool loading = false;
  bool featured = false;
  bool trending = false;

  String? categoryId;
  List<CategoryModel> cats = [];

  List<Map<String, dynamic>> brands = [];
  bool brandsLoaded = false;
  String? selectedBrandId;
  String? _existingBrandRestore;

  final String cloudName = 'dg4eabcip';
  final String uploadPreset = 'flutter_upload';

  String get cloudinaryURL =>
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';

  @override
  void initState() {
    super.initState();
    loadCategories();
    loadBrands();

    if (widget.existing != null) {
      final p = widget.existing!;
      name.text = p.name;
      price.text = p.price.toString();
      stock.text = p.stock.toString();
      featured = p.featured;
      trending = p.trending;
      categoryId = p.categoryId;
      description.text = p.description;
      _existingBrandRestore = p.brandId;
    }
  }

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    stock.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> loadCategories() async {
    final qs = await FirebaseFirestore.instance.collection('categories').get();
    cats = qs.docs.map((d) => CategoryModel.fromDoc(d)).toList();
    if (categoryId == null && cats.isNotEmpty) categoryId = cats.first.id;
    if (mounted) setState(() {});
  }

  Future<void> loadBrands() async {
    if (brandsLoaded) return; // prevent multiple loads

    brandsLoaded = false;
    if (mounted) setState(() {});

    final qs = await FirebaseFirestore.instance
        .collection('brands')
        .orderBy('name')
        .get();
    brands = qs.docs
        .map((d) => {'id': d.id, 'name': (d.data()['name'] ?? '') as String})
        .toList();

    if (_existingBrandRestore != null) {
      final exists = brands.any((b) => b['id'] == _existingBrandRestore);
      if (exists) selectedBrandId = _existingBrandRestore;
    }

    if (selectedBrandId != null &&
        !brands.any((b) => b['id'] == selectedBrandId))
      selectedBrandId = null;

    brandsLoaded = true;
    if (mounted) setState(() {});
  }

  Future<void> pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _pickedImageBytes = result.files.single.bytes;
        _fileName = result.files.single.name;
      });
    }
  }

  Future<String?> uploadToCloudinary() async {
    if (_pickedImageBytes == null) return widget.existing?.imageUrl;

    final req = http.MultipartRequest('POST', Uri.parse(cloudinaryURL));
    req.fields['upload_preset'] = uploadPreset;
    req.files.add(
      http.MultipartFile.fromBytes(
        'file',
        _pickedImageBytes!,
        filename: _fileName,
      ),
    );

    final res = await req.send();
    final body = json.decode(await res.stream.bytesToString());
    return res.statusCode == 200 ? body['secure_url'] as String? : null;
  }

  Future<void> saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.existing == null && _pickedImageBytes == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select image first')));
      return;
    }

    setState(() => loading = true);

    try {
      String? imageUrl = widget.existing?.imageUrl;
      if (_pickedImageBytes != null) imageUrl = await uploadToCloudinary();

      final data = {
        'name': name.text.trim(),
        'price': double.parse(price.text.trim()),
        'description': description.text.trim(),
        'categoryId': categoryId,
        'imageUrl': imageUrl,
        'featured': featured,
        'trending': trending,
        'stock': int.parse(stock.text.trim()),
        'brandId': selectedBrandId,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final col = FirebaseFirestore.instance.collection('products');
      if (widget.existing == null) {
        await col.add(data);
      } else {
        await col.doc(widget.existing!.id).update(data);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openDescriptionPopup() async {
    final tmp = TextEditingController(text: description.text);
    final value = await showDialog<String?>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Description'),
        content: SizedBox(
          height: 200,
          child: TextField(
            controller: tmp,
            maxLines: 10,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, tmp.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (value != null && mounted) setState(() => description.text = value);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(isEdit ? "Edit Product" : "Add Product"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ------------------------------
              // PRODUCT IMAGE PICKER
              // ------------------------------
              GestureDetector(
                onTap: pickImage,
                child: Container(
                  width: double.infinity,
                  height: 220,

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),

                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: _pickedImageBytes != null
                        ? Image.memory(_pickedImageBytes!, fit: BoxFit.contain)
                        : (isEdit && widget.existing!.imageUrl.isNotEmpty)
                        ? Image.network(
                            widget.existing!.imageUrl,
                            fit: BoxFit.contain, // PERFECT FIT
                            errorBuilder: (_, __, ___) => _placeholderImage(),
                          )
                        : _placeholderImage(),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ------------------------------
              // PRODUCT NAME
              // ------------------------------
              _inputBox(
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    border: InputBorder.none,
                  ),
                  validator: (v) {
                    final text = v?.trim() ?? "";

                    if (text.isEmpty) return "Product name is required";
                    if (text.length < 6) return "Minimum 6 characters required";
                    if (text.length > 60)
                      return "Maximum 60 characters allowed";
                    if (RegExp(r'^[0-9]+$').hasMatch(text)) {
                      return "Name cannot be only numbers";
                    }
                    if (!RegExp(r'^[A-Za-z0-9 ]+$').hasMatch(text)) {
                      return "Only letters, numbers and spaces allowed";
                    }

                    return null;
                  },
                ),
              ),

              const SizedBox(height: 14),

              // ------------------------------
              // PRICE
              // ------------------------------
              _inputBox(
                TextFormField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price',
                    border: InputBorder.none,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),

              const SizedBox(height: 14),

              // ------------------------------
              // STOCK
              // ------------------------------
              _inputBox(
                TextFormField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stock',
                    border: InputBorder.none,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),

              const SizedBox(height: 14),

              // ------------------------------
              // CATEGORY DROPDOWN
              // ------------------------------
              _inputBox(
                DropdownButtonFormField<String?>(
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: InputBorder.none,
                  ),
                  value: categoryId,
                  items: cats
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => categoryId = v),
                ),
              ),

              const SizedBox(height: 14),

              // ------------------------------
              // BRAND DROPDOWN
              // ------------------------------
              brandsLoaded == false
                  ? _loadingDropdown()
                  : _inputBox(
                      DropdownButtonFormField<String?>(
                        decoration: const InputDecoration(
                          labelText: "Brand (optional)",
                          border: InputBorder.none,
                        ),
                        value: selectedBrandId,
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text("No Brand"),
                          ),
                          ...brands.map(
                            (b) => DropdownMenuItem<String?>(
                              value: b["id"],
                              child: Text(b["name"]),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => selectedBrandId = v),
                      ),
                    ),

              const SizedBox(height: 20),

              // ------------------------------
              // FEATURED & TRENDING
              // ------------------------------
              Container(
                decoration: _boxDecoration(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text("Featured"),
                      value: featured,
                      onChanged: (v) => setState(() => featured = v),
                    ),
                    SwitchListTile(
                      title: const Text("Trending"),
                      value: trending,
                      onChanged: (v) => setState(() => trending = v),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ------------------------------
              // DESCRIPTION
              // ------------------------------
              _inputBox(
                TextFormField(
                  controller: description,
                  maxLines: 5,
                  readOnly: true,
                  onTap: _openDescriptionPopup,
                  decoration: InputDecoration(
                    labelText: "Description (Tap to edit)",
                    border: InputBorder.none,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: _openDescriptionPopup,
                    ),
                  ),
                  validator: (v) {
                    String text = v?.trim() ?? "";

                    if (text.isEmpty || text == "1" || text == "<p><br></p>") {
                      return "Description is required";
                    }

                    if (text.length < 50)
                      return "Minimum 50 characters required";
                    if (text.length > 5000) return "Maximum 5000 allowed";
                    if (RegExp(r'^[0-9]+$').hasMatch(text)) {
                      return "Description cannot be only numbers";
                    }

                    return null;
                  },
                ),
              ),

              const SizedBox(height: 20),

              // ------------------------------
              // SAVE BUTTON
              // ------------------------------
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: loading ? null : saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffdbeafe),
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 3,
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.black87)
                      : Text(
                          isEdit ? "Update Product" : "Create Product",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------
  // SMALL WIDGET HELPERS
  // --------------------------------------------
  Widget _placeholderImage() {
    return Container(
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(Icons.camera_alt, size: 40, color: Colors.grey),
      ),
    );
  }

  Widget _inputBox(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: _boxDecoration(),
      child: child,
    );
  }

  Widget _loadingDropdown() {
    return Container(
      height: 55,
      decoration: _boxDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: const [
          CircularProgressIndicator(strokeWidth: 2),
          SizedBox(width: 12),
          Text("Loading brands..."),
        ],
      ),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

// ----------------------------
// Minimal models used here
// Replace these with your actual models if you have them in separate files
// ----------------------------

class CategoryModel {
  final String id;
  final String name;
  CategoryModel({required this.id, required this.name});
  factory CategoryModel.fromDoc(DocumentSnapshot d) {
    final data = d.data() as Map<String, dynamic>;
    return CategoryModel(id: d.id, name: data['name'] ?? '');
  }
}

class Product {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String description;
  final String categoryId;
  final String? brandId;
  final bool featured;
  final bool trending;
  final int stock;
  final double averageRating;
  final int totalReviews;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.categoryId,
    required this.featured,
    required this.trending,
    required this.stock,
    required this.averageRating,
    required this.totalReviews,
    this.brandId,
  });

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      description: data['description'] ?? '',
      categoryId: data['categoryId'] ?? '',
      featured: data['featured'] ?? false,
      trending: data['trending'] ?? false,
      stock: (data['stock'] ?? 0) as int,
      averageRating: (data['averageRating'] ?? 0).toDouble(),
      totalReviews: data['totalReviews'] ?? 0,
      brandId: data['brandId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'imageUrl': imageUrl,
      'description': description,
      'categoryId': categoryId,
      'featured': featured,
      'trending': trending,
      'stock': stock,
      'brandId': brandId,
      'averageRating': averageRating,
      'totalReviews': totalReviews,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
