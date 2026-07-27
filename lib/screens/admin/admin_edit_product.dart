import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminEditProduct extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? data;

  const AdminEditProduct({super.key, this.docId, this.data});

  @override
  State<AdminEditProduct> createState() => _AdminEditProductState();
}

class _AdminEditProductState extends State<AdminEditProduct> {
  final name = TextEditingController();
  final price = TextEditingController();
  final imageUrl = TextEditingController();
  final category = TextEditingController();

  @override
  void initState() {
    super.initState();

    if (widget.data != null) {
      name.text = widget.data!['name'];
      price.text = widget.data!['price'].toString();
      imageUrl.text = widget.data!['imageUrl'];
      category.text = widget.data!['category'];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Edit Product" : "Add Product")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: "Name")),
            TextField(controller: price, decoration: const InputDecoration(labelText: "Price")),
            TextField(controller: imageUrl, decoration: const InputDecoration(labelText: "Image URL")),
            TextField(controller: category, decoration: const InputDecoration(labelText: "Category")),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                if (name.text.isEmpty ||
                    price.text.isEmpty ||
                    imageUrl.text.isEmpty ||
                    category.text.isEmpty) {
                  return;
                }

                final data = {
                  "name": name.text,
                  "price": double.parse(price.text),
                  "imageUrl": imageUrl.text,
                  "category": category.text,
                  "createdAt": DateTime.now(),
                };

                if (isEdit) {
                  await FirebaseFirestore.instance
                      .collection("products")
                      .doc(widget.docId)
                      .update(data);
                } else {
                  await FirebaseFirestore.instance
                      .collection("products")
                      .add(data);
                }

                Navigator.pop(context);
              },
              child: Text(isEdit ? "Update" : "Add"),
            )
          ],
        ),
      ),
    );
  }
}
