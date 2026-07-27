import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'admin_collections.dart';
import 'package:http/http.dart' as http;

class CollectionForm extends StatefulWidget {
  final DocumentSnapshot? existing;
  const CollectionForm({super.key, this.existing});

  @override
  State<CollectionForm> createState() => _CollectionFormState();
}

class _CollectionFormState extends State<CollectionForm> {
  // Cloudinary settings (same as other places)
  final String cloudName = "dg4eabcip";
  final String uploadPreset = "flutter_upload";

  String get cloudinaryURL =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  // Form controllers
  final _formKey = GlobalKey<FormState>();
  final TextEditingController titleCtrl = TextEditingController();
  final TextEditingController subtitleCtrl = TextEditingController();
  final TextEditingController orderCtrl = TextEditingController();
  final TextEditingController actionIdCtrl = TextEditingController();
  final TextEditingController actionNameCtrl = TextEditingController();
  final TextEditingController actionQCtrl = TextEditingController();

  // Image state
  Uint8List? pickedImageBytes;
  String? pickedImageName;
  String? imageUrl; // final url (old or newly uploaded)
  bool uploadingImage = false;

  // Action type: 'search' | 'category' | 'brand'
  String actionType = 'search';

  // Loading & saving
  bool loading = false;

  // Cached futures
  late Future<QuerySnapshot> _categoriesFuture;
  late Future<QuerySnapshot> _brandsFuture;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = FirebaseFirestore.instance.collection("categories").orderBy("name").get();
    _brandsFuture = FirebaseFirestore.instance.collection("brands").orderBy("name").get();

    // Populate fields if editing
    if (widget.existing != null) {
      final data = widget.existing!.data() as Map<String, dynamic>;
      titleCtrl.text = data['title'] ?? "";
      subtitleCtrl.text = data['subtitle'] ?? "";
      orderCtrl.text = (data['order']?.toString() ?? "0");
      final action = data['action'] as Map? ?? {};
      actionType = action['type'] ?? 'search';
      actionIdCtrl.text = action['id'] ?? "";
      actionNameCtrl.text = action['name'] ?? "";
      actionQCtrl.text = action['q'] ?? "";
      imageUrl = data['image'];
    } else {
      orderCtrl.text = "0";
      actionType = "search";
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    subtitleCtrl.dispose();
    orderCtrl.dispose();
    actionIdCtrl.dispose();
    actionNameCtrl.dispose();
    actionQCtrl.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
      allowMultiple: false,
    );
    if (res == null) return;
    setState(() {
      pickedImageBytes = res.files.first.bytes;
      pickedImageName = res.files.first.name;
    });
  }

  void removeImage() {
    setState(() {
      pickedImageBytes = null;
      pickedImageName = null;
      imageUrl = "";
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Image removed"),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<String?> uploadCloudinary(Uint8List bytes, String fileName) async {
    try {
      setState(() => uploadingImage = true);
      final req = http.MultipartRequest("POST", Uri.parse(cloudinaryURL));
      req.fields["upload_preset"] = uploadPreset;
      req.files.add(
        http.MultipartFile.fromBytes("file", bytes, filename: fileName),
      );
      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      final jsonBody = json.decode(body);
      if (streamed.statusCode == 200) {
        return jsonBody["secure_url"] as String?;
      } else {
        return null;
      }
    } catch (e) {
      debugPrint("Upload error: $e");
      return null;
    } finally {
      if (mounted) setState(() => uploadingImage = false);
    }
  }

  String? _validateOnlyLetters(String? v, String fieldName, {int min = 3}) {
    final text = v?.trim() ?? "";
    final onlyText = RegExp(r'^[a-zA-Z\s]+$');
    if (text.isEmpty) return "$fieldName is required";
    if (!onlyText.hasMatch(text)) return "$fieldName can only contain letters";
    if (text.length < min) return "$fieldName must be at least $min letters";
    return null;
  }

  Future<void> _save() async {
    // Basic validations that are outside of Form validators:
    if (pickedImageBytes == null && (imageUrl == null || imageUrl!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please upload an image."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    // action-specific validation
    if (actionType == "search") {
      final q = actionQCtrl.text.trim();
      if (q.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Search Query cannot be empty."),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (q.length < 3 || q.length > 20) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Search Query must be 3-20 characters."),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    } else {
      if (actionIdCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Please select a valid ${actionType.toUpperCase()}"),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    // order validation
    final orderText = orderCtrl.text.trim();
    final orderVal = int.tryParse(orderText);
    if (orderVal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Order must be a valid number."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      String? finalUrl = imageUrl;
      if (pickedImageBytes != null) {
        finalUrl = await uploadCloudinary(
          pickedImageBytes!,
          pickedImageName ??
              "collection_${DateTime.now().millisecondsSinceEpoch}.jpg",
        );
        if (finalUrl == null) throw "Image upload failed";
      }

      final actionData = {
        'type': actionType,
        if (actionType == 'search') 'q': actionQCtrl.text.trim(),
        if (actionType != 'search') 'id': actionIdCtrl.text.trim(),
        if (actionType != 'search') 'name': actionNameCtrl.text.trim(),
      };

      final data = {
        'title': titleCtrl.text.trim(),
        'subtitle': subtitleCtrl.text.trim(),
        'order': orderVal,
        'image': finalUrl,
        'action': actionData,
      };

      final col = FirebaseFirestore.instance.collection('top_collections');
      if (widget.existing == null) {
        await col.add(data);
      } else {
        await widget.existing!.reference.update(data);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted)
        setState(() {
          loading = false;
        });
    }
  }

  InputDecoration _fieldDecoration(String label) {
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

  // Future Dropdown helper for categories and brands (reused like dialog)
  Widget _futureCategoriesPicker() {
    return FutureBuilder<QuerySnapshot>(
      future: _categoriesFuture,
      builder: (c, s) {
        if (!s.hasData) return const LinearProgressIndicator();
        final docs = s.data!.docs;
        
        // Validate that the current actionId is actually in the list of categories
        final validIds = docs.map((d) => d.id).toSet();
        final currentVal = actionIdCtrl.text;
        final dropdownValue = validIds.contains(currentVal) ? currentVal : null;

        return DropdownButtonFormField<String>(
          key: const ValueKey('category_dropdown'),
          value: dropdownValue,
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
            setState(() {
              actionIdCtrl.text = v ?? "";
              actionNameCtrl.text = data['name'];
            });
          },
          decoration: _fieldDecoration("Select Category"),
        );
      },
    );
  }

  Widget _futureBrandsPicker() {
    return FutureBuilder<QuerySnapshot>(
      future: _brandsFuture,
      builder: (c, s) {
        if (!s.hasData) return const LinearProgressIndicator();
        final docs = s.data!.docs;

        // Validate that the current actionId is actually in the list of brands
        final validIds = docs.map((d) => d.id).toSet();
        final currentVal = actionIdCtrl.text;
        final dropdownValue = validIds.contains(currentVal) ? currentVal : null;

        return DropdownButtonFormField<String>(
          key: const ValueKey('brand_dropdown'),
          value: dropdownValue,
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
            setState(() {
              actionIdCtrl.text = v ?? "";
              actionNameCtrl.text = data['name'];
            });
          },
          decoration: _fieldDecoration("Select Brand"),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? "Edit Collection" : "Add Collection"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image card
                    GestureDetector(
                      child: // replace your previous Container(...) block with this
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            color: Colors.white,
                            width: double.infinity,
                            child: AspectRatio(
                              aspectRatio:
                                  16 /
                                  5, // adjust ratio to match your banner look (try 16/6 or 16/4)
                              child: pickedImageBytes != null
                                  ? Image.memory(
                                      pickedImageBytes!,
                                      fit: BoxFit.fitWidth,
                                      width: double.infinity,
                                    )
                                  : (imageUrl != null && imageUrl!.isNotEmpty)
                                  ? Image.network(
                                      imageUrl!,
                                      fit: BoxFit.fitWidth,
                                      width: double.infinity,
                                      loadingBuilder: (c, child, progress) {
                                        if (progress == null) return child;
                                        return Center(
                                          child: CircularProgressIndicator(),
                                        );
                                      },
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Icon(
                                          Icons.broken_image,
                                          size: 48,
                                          color: Colors.grey.shade400,
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate,
                                            size: 44,
                                            color: Colors.grey.shade400,
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            "No Image Selected",
                                            style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: pickImage,
                          icon: const Icon(Icons.image),
                          label: const Text("Select Image"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffdbeafe),
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        if (pickedImageBytes != null ||
                            (imageUrl != null && imageUrl!.isNotEmpty))
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                pickedImageBytes = null;
                                pickedImageName = null;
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

                    const SizedBox(height: 18),

                    // Title
                    TextFormField(
                      controller: titleCtrl,
                      decoration: _fieldDecoration("Title"),
                      validator: (v) => _validateOnlyLetters(v, "Title"),
                    ),

                    const SizedBox(height: 12),

                    // Subtitle
                    TextFormField(
                      controller: subtitleCtrl,
                      decoration: _fieldDecoration("Subtitle"),
                      validator: (v) => _validateOnlyLetters(v, "Subtitle"),
                    ),

                    const SizedBox(height: 12),

                    // Order
                    TextFormField(
                      controller: orderCtrl,
                      decoration: _fieldDecoration("Order (Sort)"),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty)
                          return "Order is required";
                        if (int.tryParse(v.trim()) == null)
                          return "Order must be a number";
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      "Action",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      value: actionType,
                      decoration: _fieldDecoration("Select Action"),
                      items: const [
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
                          actionType = v ?? 'search';
                          actionIdCtrl.clear();
                          actionNameCtrl.clear();
                          actionQCtrl.clear();
                        });
                      },
                    ),

                    const SizedBox(height: 10),

                    if (actionType == "search")
                      TextFormField(
                        controller: actionQCtrl,
                        decoration: _fieldDecoration(
                          "Search Query (e.g. summer)",
                        ),
                        validator: (v) {
                          if (actionType != "search") return null;

                          final text = v?.trim() ?? "";

                          // Empty check
                          if (text.isEmpty) return "Search Query is required";

                          // Minimum length
                          if (text.length < 3)
                            return "Minimum 3 characters required";

                          // Letters + spaces only
                          final regex = RegExp(r'^[A-Za-z ]+$');
                          if (!regex.hasMatch(text)) {
                            return "Only letters allowed (no digits or symbols)";
                          }

                          return null;
                        },
                      ),

                    if (actionType == "category") _futureCategoriesPicker(),
                    if (actionType == "brand") _futureBrandsPicker(),

                    const SizedBox(height: 26),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: loading ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffdbeafe),
                          foregroundColor: Colors.black87,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black87,
                                ),
                              )
                            : Text(
                                widget.existing == null
                                    ? "Create Collection"
                                    : "Save Changes",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            // overlay loader
            if (loading)
              Container(
                color: Colors.black54,
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
