import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../screens/products_screen.dart';

class FilterDrawer extends StatelessWidget {
  const FilterDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF3A86FF);
    
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 10, 15),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded, size: 24, color: Colors.black87),
                  const SizedBox(width: 12),
                  const Text(
                    "Filters",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 18, color: Colors.black54),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Categories Expansion
                    _buildSectionHeader("Categories"),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
                      builder: (context, snap) {
                        if (!snap.hasData) return const SizedBox.shrink();
                        final docs = snap.data!.docs;
                        return Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            initiallyExpanded: true,
                            tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                            childrenPadding: const EdgeInsets.only(left: 20, bottom: 10),
                            title: const Text(
                              "Categories",
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87),
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.category_outlined, size: 18, color: primaryColor),
                            ),
                            children: docs.map((d) {
                              final data = d.data() as Map<String, dynamic>;
                              final name = data['name'] ?? '';
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                                dense: true,
                                visualDensity: VisualDensity.compact,
                                title: Text(name, style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
                                trailing: Icon(Icons.chevron_right, size: 16, color: Colors.grey.shade300),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => ProductsScreen(title: name, categoryId: d.id)));
                                },
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Divider(height: 1),
                    ),

                    // Brands Expansion
                    _buildSectionHeader("Brands"),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('brands').orderBy('name').snapshots(),
                      builder: (context, snap) {
                        if (!snap.hasData) return const SizedBox.shrink();
                        final docs = snap.data!.docs;
                        return Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                            childrenPadding: const EdgeInsets.only(left: 20, bottom: 10),
                            title: const Text(
                              "Popular Brands",
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87),
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.verified_outlined, size: 18, color: Colors.orange),
                            ),
                            children: docs.map((d) {
                              final data = d.data() as Map<String, dynamic>;
                              final name = data['name'] ?? '';
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                                dense: true,
                                visualDensity: VisualDensity.compact,
                                title: Text(name, style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
                                trailing: Icon(Icons.chevron_right, size: 16, color: Colors.grey.shade300),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => ProductsScreen(title: name, brandId: d.id)));
                                },
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Divider(height: 1),
                    ),

                    // Quick Filters
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Quick Filters",
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _buildQuickFilterChip(
                                context,
                                label: "Featured",
                                icon: Icons.star_outline,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => ProductsScreen(title: "Featured", searchQuery: "")));
                                },
                              ),
                              _buildQuickFilterChip(
                                context,
                                label: "Trending",
                                icon: Icons.trending_up,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => ProductsScreen(title: "Trending", searchQuery: "")));
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 10, bottom: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Colors.grey.shade500,
        ),
      ),
    );
  }

  Widget _buildQuickFilterChip(BuildContext context, {required String label, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.black87),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }
}
