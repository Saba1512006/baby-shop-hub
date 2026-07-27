import 'package:cloud_firestore/cloud_firestore.dart';

class AppOrder {
  final String id;
  final List<dynamic> items; // cart items
  final double total;
  final DateTime createdAt;

  AppOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.createdAt,
  });

  factory AppOrder.fromMap(String id, Map<String, dynamic> map) {
    return AppOrder(
      id: id,
      items: map['items'] ?? [],
      total: (map['total'] ?? 0).toDouble(),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}
