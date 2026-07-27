// lib/screens/admin_collections.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'collection_form.dart';

class AdminCollections extends StatefulWidget {
  const AdminCollections({super.key});

  @override
  State<AdminCollections> createState() => _AdminCollectionsState();
}

class _AdminCollectionsState extends State<AdminCollections> {
  final cloudName = "dg4eabcip";
  final uploadPreset = "flutter_upload";

  String get cloudinaryURL =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  bool loading = false;

  // --- SEARCH STATE ---
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = "";

  Future<String?> uploadCloudinary(Uint8List bytes, String fileName) async {
    try {
      final req = http.MultipartRequest("POST", Uri.parse(cloudinaryURL));
      req.fields["upload_preset"] = uploadPreset;
      req.files.add(
        http.MultipartFile.fromBytes("file", bytes, filename: fileName),
      );

      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      final jsonBody = json.decode(body);

      return streamed.statusCode == 200 ? jsonBody["secure_url"] : null;
    } catch (e) {
      debugPrint("Upload error: $e");
      return null;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---- TEXT FIELD (kept for reuse if needed) ----
  Widget _textField(
    TextEditingController ctrl,
    String label, {
    bool number = false,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const UnderlineInputBorder(),
      ),
    );
  }

  // ---- DROPDOWN STYLE ----
  InputDecoration _dropdownDecoration() {
    return InputDecoration(
      border: const UnderlineInputBorder(),
      labelText: "Select Action",
    );
  }

  // ---- CATEGORY / BRAND FUTURES (unchanged) ----
  Widget _futureCategories(
    TextEditingController idCtrl,
    TextEditingController nameCtrl,
    Function(void Function()) setLocal,
  ) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection("categories")
          .orderBy("name")
          .get(),
      builder: (c, s) {
        if (!s.hasData) return const LinearProgressIndicator();
        final docs = s.data!.docs;

        return DropdownButtonFormField(
          decoration: _dropdownDecoration(),
          items: docs.map((d) {
            final data = d.data() as Map<String, dynamic>;
            return DropdownMenuItem(
              value: d.id,
              child: Text(data['name'] ?? ''),
            );
          }).toList(),
          onChanged: (v) {
            final doc = docs.firstWhere((e) => e.id == v);
            final data = doc.data() as Map;
            setLocal(() {
              idCtrl.text = v!;
              nameCtrl.text = data['name'];
            });
          },
        );
      },
    );
  }

  Widget _futureBrands(
    TextEditingController idCtrl,
    TextEditingController nameCtrl,
    Function(void Function()) setLocal,
  ) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection("brands")
          .orderBy("name")
          .get(),
      builder: (c, s) {
        if (!s.hasData) return const LinearProgressIndicator();
        final docs = s.data!.docs;

        return DropdownButtonFormField(
          decoration: _dropdownDecoration(),
          items: docs.map((d) {
            final data = d.data() as Map<String, dynamic>;
            return DropdownMenuItem(
              value: d.id,
              child: Text(data['name'] ?? ''),
            );
          }).toList(),
          onChanged: (v) {
            final doc = docs.firstWhere((e) => e.id == v);
            final data = doc.data() as Map;
            setLocal(() {
              idCtrl.text = v!;
              nameCtrl.text = data['name'];
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Manage Collections",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
      ),

      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 12, right: 8),
        child: FloatingActionButton.extended(
          backgroundColor: const Color(0xffdbeafe),
          foregroundColor: Colors.black87,
          elevation: 4,
          icon: const Icon(Icons.add),
          label: const Text(
            "Add Collection",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CollectionForm()),
            );
          },
        ),
      ),

      body: Stack(
        children: [
          Column(
            children: [
              // ---------------- SEARCH BAR (same style as category page) ----------------
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: "Search collections...",
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) {
                    final q = v.trim().toLowerCase();

                    // allow alphanumeric and spaces only
                    if (!RegExp(r'^[A-Za-z0-9 ]*$').hasMatch(q)) return;

                    setState(() {
                      if (q.length < 2) {
                        _searchQuery = "";
                      } else {
                        _searchQuery = q;
                      }
                    });
                  },
                ),
              ),

              const SizedBox(height: 10),

              // ---------------- STREAM / LIST ----------------
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('top_collections')
                      .orderBy('order')
                      .snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final allDocs = snap.data!.docs;

                    final docs = allDocs.where((d) {
                      final title = (d['title'] ?? "").toString().toLowerCase();
                      final subtitle =
                          (d['subtitle'] ?? "").toString().toLowerCase();
                      if (_searchQuery.isEmpty) return true;
                      return title.contains(_searchQuery) ||
                          subtitle.contains(_searchQuery);
                    }).toList();

                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No collections found",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final d = docs[i];
                        final data = d.data() as Map<String, dynamic>;

                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 2,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),

                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey.shade200,
                                child: Image.network(
                                  data['image'] ?? "",
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.broken_image),
                                ),
                              ),
                            ),

                            title: Text(
                              data['title'] ?? "",
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),

                            subtitle: Text(
                              "${data['subtitle']} (Order: ${data['order']})",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),

                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CollectionForm(existing: d),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (c) => AlertDialog(
                                        title: const Text("Delete?"),
                                        content: const Text(
                                          "Are you sure you want to delete this collection?",
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(c, false),
                                            child: const Text("Cancel"),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(c, true),
                                            child: const Text("Delete"),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (ok == true) {
                                      await d.reference.delete();
                                    }
                                  },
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

          if (loading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
