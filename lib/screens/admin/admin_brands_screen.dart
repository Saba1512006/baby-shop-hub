// lib/screens/admin/admin_brands_screen.dart   (FINAL UPDATED)

import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminBrandsScreen extends StatefulWidget {
  const AdminBrandsScreen({super.key});

  @override
  State<AdminBrandsScreen> createState() => _AdminBrandsScreenState();
}

class _AdminBrandsScreenState extends State<AdminBrandsScreen> {
  String search = "";

  bool _validateBrandName(String name) {
    if (name.isEmpty) {
      _showError("Brand name is required");
      return false;
    }
    if (name.length < 3) {
      _showError("Brand name must be at least 3 characters");
      return false;
    }
    if (name.length > 30) {
      _showError("Brand name cannot exceed 30 characters");
      return false;
    }
    if (!RegExp(r"^[A-Za-z ]+$").hasMatch(name)) {
      _showError("Only letters and spaces allowed");
      return false;
    }
    return true;
  }

  Future<bool> _isBrandDuplicate(String name, {String? excludeId}) async {
    final q = await FirebaseFirestore.instance
        .collection("brands")
        .where("nameLower", isEqualTo: name.toLowerCase())
        .get();

    if (q.docs.isEmpty) return false;

    if (excludeId != null && q.docs.first.id == excludeId) {
      return false;
    }

    return true;
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  final cloudName = "dg4eabcip";
  final uploadPreset = "flutter_upload";

  String get cloudinaryURL =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  bool loading = false;

  Future<Map<String, dynamic>?> pickLocalImage() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (res != null && res.files.isNotEmpty) {
      return {"bytes": res.files.first.bytes, "name": res.files.first.name};
    }
    return null;
  }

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

      if (streamed.statusCode == 200) {
        return jsonBody["secure_url"];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> openBrandDialog({
    DocumentSnapshot<Map<String, dynamic>>? existing,
  }) async {
    final nameCtrl = TextEditingController(
      text: existing?.data()?['name'] ?? "",
    );

    Uint8List? imageBytes;
    String? imageName;
    final oldImage = existing?.data()?["imageUrl"];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            existing == null ? "Add Brand" : "Edit Brand",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final img = await pickLocalImage();
                    if (img != null) {
                      setLocal(() {
                        imageBytes = img["bytes"];
                        imageName = img["name"];
                      });
                    }
                  },
                  child: Container(
                    height: 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: imageBytes != null
                          ? Image.memory(imageBytes!, fit: BoxFit.cover)
                          : (existing != null && oldImage != null
                                ? Image.network(oldImage, fit: BoxFit.cover)
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.image,
                                        size: 40,
                                        color: Colors.black45,
                                      ),
                                      SizedBox(height: 8),
                                      Text("Tap to select image"),
                                    ],
                                  )),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Input
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: "Brand Name",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // BUTTONS
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),

            // Save Button (MATCHING THEME)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffdbeafe),
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                final name = nameCtrl.text.trim();

                if (!_validateBrandName(name)) return;

                if (existing == null) {
                  if (await _isBrandDuplicate(name)) {
                    _showError("Brand already exists");
                    return;
                  }
                } else {
                  if (await _isBrandDuplicate(name, excludeId: existing.id)) {
                    _showError("Brand already exists");
                    return;
                  }
                }

                if (existing == null && imageBytes == null) {
                  _showError("Select image");
                  return;
                }

                Navigator.pop(ctx);
                setState(() => loading = true);

                String? finalUrl = oldImage;

                if (imageBytes != null) {
                  finalUrl = await uploadCloudinary(imageBytes!, imageName!);
                }

                final col = FirebaseFirestore.instance.collection("brands");

                if (existing == null) {
                  await col.add({
                    "name": name,
                    "nameLower": name.toLowerCase(),
                    "imageUrl": finalUrl,
                    "createdAt": FieldValue.serverTimestamp(),
                  });
                } else {
                  await col.doc(existing.id).update({
                    "name": name,
                    "nameLower": name.toLowerCase(),
                    "imageUrl": finalUrl,
                  });
                }

                setState(() => loading = false);
              },
              child: const Text(
                "Save",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> deleteBrand(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final brandId = doc.id;

    final check = await FirebaseFirestore.instance
        .collection("products")
        .where("brandId", isEqualTo: brandId)
        .limit(1)
        .get();

    if (check.docs.isNotEmpty) {
      _showError("Cannot delete. Products are using this brand.");
      return;
    }

    final ok =
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Delete Brand"),
            content: Text(
              "Are you sure you want to delete \"${doc['name']}\"?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text("Cancel"),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text("Delete"),
              ),
            ],
          ),
        ) ??
        false;

    if (!ok) return;

    await FirebaseFirestore.instance.collection("brands").doc(brandId).delete();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Brand deleted")));
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection("brands")
        .orderBy("createdAt", descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Manage Brands"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xffdbeafe),
        foregroundColor: Colors.black87,
        icon: const Icon(Icons.add),
        label: const Text("Add Brand"),
        onPressed: () => openBrandDialog(),
      ),

      body: Stack(
        children: [
          Column(
            children: [
              // SEARCH BAR
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: "Search brand...",
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onChanged: (v) {
                    final q = v.trim().toLowerCase();

                    if (!RegExp(r'^[A-Za-z ]*$').hasMatch(q)) return;

                    setState(() {
                      if (q.length < 3) {
                        search = "";
                      } else {
                        search = q;
                      }
                    });
                  },
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: stream,
                  builder: (ctx, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    var docs = snap.data!.docs;

                    if (search.isNotEmpty) {
                      docs = docs.where((d) {
                        final name = (d.data()['name'] ?? "")
                            .toString()
                            .toLowerCase();
                        return name.contains(search);
                      }).toList();
                    }

                    if (docs.isEmpty) {
                      return const Center(child: Text("No brands found"));
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) {
                        final d = docs[i];
                        final data = d.data();

                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: Colors.grey.shade200,
                                backgroundImage: data["imageUrl"] != null
                                    ? NetworkImage(data["imageUrl"])
                                    : null,
                                child: data["imageUrl"] == null
                                    ? const Icon(Icons.storefront, size: 30)
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  data["name"] ?? "",
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              PopupMenuButton(
                                onSelected: (v) {
                                  if (v == "edit") {
                                    openBrandDialog(existing: d);
                                  }
                                  if (v == "delete") deleteBrand(d);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: "edit",
                                    child: Text("Edit"),
                                  ),
                                  PopupMenuItem(
                                    value: "delete",
                                    child: Text("Delete"),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),

          if (loading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
