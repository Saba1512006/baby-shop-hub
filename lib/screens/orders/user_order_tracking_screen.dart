import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserOrderTrackingScreen extends StatelessWidget {
  final String orderId;
  const UserOrderTrackingScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('orders').doc(orderId);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Track Your Order"),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (_, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return const Center(child: Text("Order not found"));
          }

          final data = snapshot.data!.data()!;
          final status = data["status"] ?? "Pending";
          final createdAt = (data["createdAt"] as Timestamp?)?.toDate();

          // NEW CANCEL FIELDS
          final cancelledByRole = data["cancelledByRole"];


          // USER SIDE TEXT FIX
          String cancelledTextUser = "";
          if (status == "Cancelled") {
            if (cancelledByRole == "User") {
              cancelledTextUser = "Cancelled by You";
            } else if (cancelledByRole == "Seller") {
              cancelledTextUser = "Cancelled by Seller";
            } else {
              cancelledTextUser = "Cancelled";
            }
          }

          final stages = ["Pending", "Shipped", "Delivered"];

          int index;
          if (status == "Cancelled") {
            index = -1;
          } else {
            index = stages.indexOf(status);
            if (index < 0) index = 0;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SUMMARY CARD — UI SAME
                Card(
                  elevation: 4,
                  shadowColor: Colors.black12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Order ID",
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey.shade600)),
                        const SizedBox(height: 4),
                        Text(orderId,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),

                        Text("Placed on",
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey.shade600)),
                        const SizedBox(height: 4),
                        Text(
                          "${createdAt?.toString().substring(0, 19)}",
                          style: const TextStyle(fontSize: 15),
                        ),

                        const SizedBox(height: 18),

                        Row(
                          children: [
                            Icon(
                              status == "Delivered"
                                  ? Icons.check_circle
                                  : status == "Cancelled"
                                      ? Icons.cancel
                                      : Icons.local_shipping_outlined,
                              color: status == "Delivered"
                                  ? Colors.green
                                  : status == "Cancelled"
                                      ? Colors.red
                                      : Colors.orange,
                              size: 26,
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Status: $status",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: status == "Delivered"
                                        ? Colors.green
                                        : status == "Shipped"
                                            ? Colors.orange
                                            : status == "Pending"
                                                ? Colors.orange
                                                : Colors.red,
                                  ),
                                ),

                                // FIXED TEXT FOR USER SIDE
                                if (status == "Cancelled")
                                  Text(
                                    cancelledTextUser,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.red,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),

                                Text(
                                  status == "Delivered"
                                      ? "Your order has been delivered."
                                      : status == "Shipped"
                                          ? "Your order is on the way."
                                          : status == "Cancelled"
                                              ? "Your order was cancelled."
                                              : "Your order is being processed.",
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: status == "Delivered"
                                        ? Colors.green
                                        : status == "Cancelled"
                                            ? Colors.red
                                            : Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // TIMELINE UI — SAME
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: stages.asMap().entries.map((entry) {
                      int i = entry.key;
                      String stage = entry.value;

                      if (status == "Cancelled") {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                if (i != stages.length - 1)
                                  Container(width: 2, height: 55, color: Colors.red),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Cancelled",
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),

                                // FIXED USER SIDE TEXT
                                Text(
                                  cancelledTextUser,
                                  style: const TextStyle(
                                      fontSize: 14, color: Colors.red),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ],
                        );
                      }

                      bool completed = i < index;
                      bool active = i == index;

                      String sub = completed
                          ? "Completed"
                          : active
                              ? (status == "Delivered"
                                  ? "Completed"
                                  : "In Progress")
                              : "Pending";

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: completed || active
                                      ? Colors.green
                                      : Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (i != stages.length - 1)
                                Container(
                                  width: 2,
                                  height: 55,
                                  color: completed || active
                                      ? Colors.green
                                      : Colors.grey.shade300,
                                ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stage,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: completed || active
                                      ? Colors.black
                                      : Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                sub,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: sub == "Completed"
                                      ? Colors.green
                                      : sub == "In Progress"
                                          ? Colors.orange
                                          : Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 22),
                            ],
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 20),

                // USER CANCEL BUTTON
              Center(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.cancel_outlined),

                  // BUTTON STYLE (Disable if not Pending)
                  style: ElevatedButton.styleFrom(
                    backgroundColor: status == "Pending" ? Colors.red : Colors.grey.shade400,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  ),

                  // ON PRESSED LOGIC
                  onPressed: status != "Pending"
                      ? null // Fully disabled if not Pending
                      : () async {
                          // Pending → Cancel allowed
                          await ref.update({
                            "status": "Cancelled",
                            "cancelledByRole": "User",
                            "cancelledByName": data["userName"] ?? "User",
                          });

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Your order has been cancelled."),
                              ),
                            );
                          }
                        },

                  label: const Text(
                    "Cancel Order",
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              )


              ],
            ),
          );
        },
      ),
    );
  }
}
