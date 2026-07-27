import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // <-- Timestamp yahan se aata hai

class OrderDetailsScreen extends StatelessWidget {
  final Map data;
  const OrderDetailsScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final items = data["items"] as List;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Order Details"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            "Total Amount: Rs ${data['total']}",
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            "Date: ${(data['createdAt'] as Timestamp).toDate()}",
            style: const TextStyle(fontSize: 16),
          ),

          const SizedBox(height: 20),
          const Divider(),

          const Text(
            "Items",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          ...items.map((e) {
            return ListTile(
              title: Text(e["name"]),
              subtitle: Text("Qty: ${e["qty"]}"),
              trailing: Text("Rs ${e["price"]}"),
            );
          })
        ],
      ),
    );
  }
}
