// lib/screens/order_confirmation_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'user_order_history.dart';
import '../home_screen.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final String orderId;
  final DateTime date;
  final double total;

  const OrderConfirmationScreen({
    super.key,
    required this.orderId,
    required this.date,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd().add_jm();
    return Scaffold(
      appBar: AppBar(title: const Text("Order Confirmation")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 72,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            const Text(
              "Thank you for your order",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text("Order ID: $orderId"),
            const SizedBox(height: 4),
            Text("Date: ${df.format(date)}"),
            const SizedBox(height: 4),
            Text("Total: Rs ${NumberFormat('#,###').format(total)}"),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                // go to orders page
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const UserOrderHistory()),
                );
              },
              child: const Text("View Orders"),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                );
              },
              child: const Text("Back to Home"),
            ),
          ],
        ),
      ),
    );
  }
}
