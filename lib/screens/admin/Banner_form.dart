import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class BannerForm extends StatefulWidget {
  final DocumentSnapshot? existing;
  const BannerForm({super.key, this.existing});

  @override
  State<BannerForm> createState() => _BannerFormState();
}

class _BannerFormState extends State<BannerForm> {
  final String cloudName = "dg4eabcip";
  final String uploadPreset = "flutter_upload";

  String get cloudinaryURL =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  final _formKey = GlobalKey<FormState>();

  final TextEditingController orderCtrl = TextEditingController();
  final TextEditingController actionIdCtrl = TextEditingController();
  final TextEditingController actionNameCtrl = TextEditingController();
  final TextEditingController actionQCtrl = TextEditingController();

  Uint8List? pickedImageBytes;
  String? pickedImageName;
  String? imageUrl;

  bool loading = false;
  bool uploading = false;

  late Future<QuerySnapshot> _categoriesFuture;
  late Future<QuerySnapshot> _brandsFuture;

  String actionType = "none";

  @override
  void initState() {
    super.initState();
    _categoriesFuture = FirebaseFirestore.instance.collection("categories").orderBy("name").get();
    _brandsFuture = FirebaseFirestore.instance.collection("brands").orderBy("name").get();

    if (widget.existing != null) {
      final data = widget.existing!.data() as Map<String, dynamic>;

      orderCtrl.text = "${data['order'] ?? 0}";
      imageUrl = data['image'];

      final action = data['action'] as Map? ?? {};
      actionType = action['type'] ?? "none";
      actionIdCtrl.text = action['id'] ?? "";
      actionNameCtrl.text = action['name'] ?? "";
      actionQCtrl.text = action['q'] ?? "";
    } else {
      orderCtrl.text = "0";
      actionType = "none";
    }
  }

  Future<void> pickImage() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (res == null) return;

    setState(() {
      pickedImageBytes = res.files.first.bytes;
      pickedImageName = res.files.first.name;
    });
  }

  Future<String?> uploadCloudinary(Uint8List bytes, String fileName) async {
    try {
      setState(() => uploading = true);

      final req = http.MultipartRequest("POST", Uri.parse(cloudinaryURL));
      req.fields["upload_preset"] = uploadPreset;
      req.files.add(
        http.MultipartFile.fromBytes("file", bytes, filename: fileName),
      );

      final resp = await req.send();
      final body = await resp.stream.bytesToString();
      final jsonBody = json.decode(body);

      if (resp.statusCode == 200) return jsonBody["secure_url"];
    } catch (_) {}
    return null;
  }

  InputDecoration field(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> save() async {
    if (pickedImageBytes == null && (imageUrl == null || imageUrl!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Image is required"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final order = int.tryParse(orderCtrl.text.trim());
    if (order == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Order must be a number")));
      return;
    }

    if (actionType == "search") {
      final q = actionQCtrl.text.trim();
      if (q.isEmpty || q.length < 2) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Search query too short")));
        return;
      }
    }

    if ((actionType == "brand" || actionType == "category") &&
        actionIdCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select a valid $actionType")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      String? finalUrl = imageUrl;
      if (pickedImageBytes != null) {
        finalUrl = await uploadCloudinary(
          pickedImageBytes!,
          pickedImageName ?? "banner_${DateTime.now().millisecondsSinceEpoch}",
        );
      }

      final action = {
        "type": actionType,
        if (actionType == "search") "q": actionQCtrl.text.trim(),
        if (actionType != "none" && actionType != "search")
          "id": actionIdCtrl.text.trim(),
        if (actionType != "none" && actionType != "search")
          "name": actionNameCtrl.text.trim(),
      };

      final data = {"image": finalUrl, "order": order, "action": action};

      final col = FirebaseFirestore.instance.collection("home_banners");

      if (widget.existing == null) {
        await col.add(data);
      } else {
        await widget.existing!.reference.update(data);
      }

      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? "Edit Banner" : "Add Banner"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      backgroundColor: const Color(0xFFF5F7FB),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      color: Colors.white,
                      width: double.infinity,
                      child: AspectRatio(
                        aspectRatio: 16 / 5, // Banner ka perfect landscape look
                        child: pickedImageBytes != null
                            ? Image.memory(
                                pickedImageBytes!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                              )
                            : (imageUrl != null && imageUrl!.isNotEmpty)
                            ? Image.network(
                                imageUrl!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                loadingBuilder: (c, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                },
                                errorBuilder: (_, __, ___) => Center(
                                  child: Icon(
                                    Icons.broken_image,
                                    size: 48,
                                    color: Colors.grey,
                                  ),
                                ),
                              )
                            : Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(
                                      Icons.add_photo_alternate,
                                      size: 44,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      "No Image Selected",
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Hint Text
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.1)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18, color: Colors.blue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "size: 1920 x 500",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade900,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: pickImage,
                        icon: const Icon(Icons.image),
                        label: const Text("Change Image"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffdbeafe),
                          foregroundColor: Colors.black87,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (pickedImageBytes != null ||
                          (imageUrl != null && imageUrl!.isNotEmpty))
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              pickedImageBytes = null;
                              imageUrl = "";
                            });
                          },
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: const Text(
                            "Remove",
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  TextFormField(
                    controller: orderCtrl,
                    keyboardType: TextInputType.number,
                    decoration: field("Order (Sort)"),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? "Required" : null,
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    "Action",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),

                  const SizedBox(height: 10),

                  DropdownButtonFormField(
                    value: actionType,
                    decoration: field("Select Action"),
                    items: const [
                      DropdownMenuItem(value: "none", child: Text("No Action")),
                      DropdownMenuItem(
                        value: "search",
                        child: Text("Search Query"),
                      ),
                      DropdownMenuItem(
                        value: "category",
                        child: Text("Open Category"),
                      ),
                      DropdownMenuItem(
                        value: "brand",
                        child: Text("Open Brand"),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() {
                        actionType = v!;
                        actionIdCtrl.clear();
                        actionNameCtrl.clear();
                        actionQCtrl.clear();
                      });
                    },
                  ),

                  if (actionType == "search") ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: actionQCtrl,
                      decoration: field("Search Query (e.g. baby)"),
                      validator: (v) {
                        if (actionType != "search") return null;

                        final text = v?.trim() ?? "";

                        if (text.isEmpty) return "Search query is required";
                        if (text.length < 3)
                          return "Minimum 3 characters required";

                        // Only A–Z letters + spaces allowed
                        final regex = RegExp(r'^[A-Za-z ]+$');
                        if (!regex.hasMatch(text)) {
                          return "Only letters allowed (no numbers or symbols)";
                        }

                        return null;
                      },
                    ),
                  ],

                  if (actionType == "category")
                    FutureBuilder<QuerySnapshot>(
                      future: _categoriesFuture,
                      builder: (_, s) {
                        if (!s.hasData) return const LinearProgressIndicator();
                        final docs = s.data!.docs;

                        // Check if the current actionId exists in the fetched docs
                        final validIds = docs.map((d) => d.id).toSet();
                        final currentVal = actionIdCtrl.text;
                        final dropdownValue = validIds.contains(currentVal) ? currentVal : null;

                        return DropdownButtonFormField<String>(
                          key: const ValueKey('category_dropdown'),
                          value: dropdownValue,
                          decoration: field("Select Category"),
                          items: docs.map((d) {
                            final m = d.data() as Map<String, dynamic>;
                            return DropdownMenuItem(
                              value: d.id,
                              child: Text(m["name"] ?? "Unknown"),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            final doc = docs.firstWhere((e) => e.id == v);
                            final m = doc.data() as Map<String, dynamic>;
                            setState(() {
                              actionIdCtrl.text = v;
                              actionNameCtrl.text = m["name"] ?? "";
                            });
                          },
                        );
                      },
                    ),

                  if (actionType == "brand")
                    FutureBuilder<QuerySnapshot>(
                      future: _brandsFuture,
                      builder: (_, s) {
                        if (!s.hasData) return const LinearProgressIndicator();
                        final docs = s.data!.docs;

                        // Check if the current actionId exists in the fetched docs
                        final validIds = docs.map((d) => d.id).toSet();
                        final currentVal = actionIdCtrl.text;
                        final dropdownValue = validIds.contains(currentVal) ? currentVal : null;

                        return DropdownButtonFormField<String>(
                          key: const ValueKey('brand_dropdown'),
                          value: dropdownValue,
                          decoration: field("Select Brand"),
                          items: docs.map((d) {
                            final m = d.data() as Map<String, dynamic>;
                            return DropdownMenuItem(
                              value: d.id,
                              child: Text(m["name"] ?? "Unknown"),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            final doc = docs.firstWhere((e) => e.id == v);
                            final m = doc.data() as Map<String, dynamic>;

                            setState(() {
                              actionIdCtrl.text = v;
                              actionNameCtrl.text = m["name"] ?? "";
                            });
                          },
                        );
                      },
                    ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: loading ? null : save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffdbeafe),
                        foregroundColor: Colors.black87,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: loading
                          ? const CircularProgressIndicator()
                          : Text(
                              widget.existing == null
                                  ? "Create Banner"
                                  : "Save Changes",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (loading)
            Container(
              color: Colors.black38,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
