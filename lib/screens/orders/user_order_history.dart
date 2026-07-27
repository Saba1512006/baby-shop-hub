import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'order_view_screen.dart';
import 'package:intl/intl.dart';

import 'user_order_tracking_screen.dart';

class UserOrderHistory extends StatelessWidget {
  const UserOrderHistory({super.key});

  Color _statusColor(String status) {
    switch (status) {
      case "Shipped":
        return Colors.blue;
      case "Delivered":
        return Colors.green;
      case "Cancelled":
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().firebaseUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text("Not logged in")),
      );
    }

    final ref = FirebaseFirestore.instance
        .collection("orders")
        .where("userId", isEqualTo: uid)
        .orderBy("createdAt", descending: true);

    return Scaffold(
      appBar: AppBar(title: const Text("Order History")),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text("No orders yet"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final id = docs[i].id;
              final data = docs[i].data();

              final total = data["total"];
              final status = data["status"] ?? "Pending";
              final items = List<Map<String, dynamic>>.from(data["items"]);

              DateTime date;
              final raw = data["createdAt"];
              date = raw is Timestamp ? raw.toDate() : DateTime.now();

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Date: ${date.toString().substring(0, 19)}",
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 5),

                              Chip(
                                label: Text(status),
                                backgroundColor:
                                    _statusColor(status).withOpacity(0.2),
                                labelStyle: TextStyle(
                                  color: _statusColor(status),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          // Total
                       Text(
  "Rs ${NumberFormat('#,###').format(total)}",
  style: const TextStyle(
    fontSize: 18,
    color: Colors.green,
    fontWeight: FontWeight.bold,
  ),
),

                        ],
                      ),

                      const Divider(),

                      // Items
                      Column(
                        children: items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    item["imageUrl"],
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 12),

                                Expanded(
                                  child: Text(
                                    item["name"],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),

                                Text("x${item["qty"]}"),
                                const SizedBox(width: 10),
                    Text("Rs ${NumberFormat('#,###').format(item["price"])}"),
                              ],
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderViewScreen(
                                    orderId: id,
                                    data: data,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.receipt_long),
                            label: const Text("View Details"),
                          ),
                        ],
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.remove_red_eye, color: Colors.blue),
                            label: const Text(
                              "Track Order",
                              style: TextStyle(color: Colors.blue),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      UserOrderTrackingScreen(orderId: id),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
