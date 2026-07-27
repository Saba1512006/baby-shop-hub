import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminCategoryManager extends StatefulWidget {
  const AdminCategoryManager({super.key});

  @override
  State<AdminCategoryManager> createState() => _AdminCategoryManagerState();
}

class _AdminCategoryManagerState extends State<AdminCategoryManager> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();

  String _searchQuery = "";

  // ---------------- VALIDATION ----------------
  String? _validateCategoryInput(String? v) {
    final text = v?.trim() ?? "";

    if (text.isEmpty) return "Category name is required";
    if (text.length < 3) return "Minimum 3 characters required";
    if (text.length > 30) return "Maximum 30 characters allowed";

    if (!RegExp(r'^[A-Za-z ]+$').hasMatch(text)) {
      return "Only letters allowed (no numbers or symbols)";
    }

    return null;
  }

  // ---------------- ADD CATEGORY ----------------
  Future<void> _addCategoryDialog() async {
    _nameCtrl.clear();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Add Category"),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: "Category Name",
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: _validateCategoryInput,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffdbeafe),
                foregroundColor: Colors.black87,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                await FirebaseFirestore.instance.collection("categories").add({
                  "name": _nameCtrl.text.trim(),
                  "createdAt": FieldValue.serverTimestamp(),
                });

                Navigator.pop(context);
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  // ---------------- EDIT CATEGORY ----------------
  Future<void> _editCategoryDialog(String id, String oldName) async {
    _nameCtrl.text = oldName;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Edit Category"),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: "Category Name",
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: _validateCategoryInput,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffdbeafe),
                foregroundColor: Colors.black87,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                await FirebaseFirestore.instance
                    .collection("categories")
                    .doc(id)
                    .update({"name": _nameCtrl.text.trim()});

                Navigator.pop(context);
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  // ---------------- DELETE CATEGORY ----------------
  Future<void> _deleteCategory(String id) async {
    final productSnap = await FirebaseFirestore.instance
        .collection("products")
        .where("categoryId", isEqualTo: id)
        .get();

    if (productSnap.docs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("This category cannot be deleted. Delete its products first."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    await FirebaseFirestore.instance.collection("categories").doc(id).delete();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Category deleted"), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection("categories")
        .orderBy("createdAt", descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Categories"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),

      // ADD NEW BUTTON
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCategoryDialog,
        backgroundColor: const Color(0xffdbeafe),
        foregroundColor: Colors.black87,
        icon: const Icon(Icons.add),
        label: const Text("Add Category"),
      ),

      body: Column(
        children: [
          // ---------------- SEARCH BAR ----------------
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: "Search categories...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) {
                final q = v.trim();

                if (!RegExp(r'^[A-Za-z ]*$').hasMatch(q)) return;

                setState(() {
                  if (q.length < 3) {
                    _searchQuery = "";
                  } else {
                    _searchQuery = q.toLowerCase();
                  }
                });
              },
            ),
          ),

          const SizedBox(height: 10),

          // ---------------- CATEGORY LIST ----------------
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: ref.snapshots(),
              builder: (_, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final filtered = snap.data!.docs.where((d) {
                  final name = (d['name'] ?? "").toString().toLowerCase();
                  if (_searchQuery.isEmpty) return true;
                  return name.contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      "No categories found",
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final id = filtered[i].id;
                    final data = filtered[i].data() as Map<String, dynamic>;
                    final name = data["name"] ?? "Unnamed";

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                      color: Colors.white,
                      child: ListTile(
                        title: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _editCategoryDialog(id, name),
                              icon: const Icon(Icons.edit, color: Colors.blue),
                            ),
                            IconButton(
                              onPressed: () => _deleteCategory(id),
                              icon: const Icon(Icons.delete, color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
