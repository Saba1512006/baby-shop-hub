import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String description;
  final String categoryId;

  final String? brandId;

  final bool featured;
  final int stock;

  final double averageRating;
  final int totalReviews;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.categoryId,
    required this.featured,
    required this.stock,
    required this.averageRating,
    required this.totalReviews,
    required this.createdAt,
    this.brandId,
  });

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      description: data['description'] ?? '',
      categoryId: data['categoryId'] ?? '',
      featured: data['featured'] ?? false,
      stock: (data['stock'] ?? 0) as int,
      averageRating: (data['averageRating'] ?? 0).toDouble(),
      totalReviews: data['totalReviews'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      brandId: data['brandId'],
    );
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      description: map['description'] ?? '',
      categoryId: map['categoryId'] ?? '',
      featured: map['featured'] ?? false,
      stock: (map['stock'] ?? 0) as int,
      averageRating: (map['averageRating'] ?? 0).toDouble(),
      totalReviews: map['totalReviews'] ?? 0,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now(),
      brandId: map['brandId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "price": price,
      "imageUrl": imageUrl,
      "description": description,
      "categoryId": categoryId,
      "featured": featured,
      "stock": stock,
      "brandId": brandId,
      "averageRating": averageRating,
      "totalReviews": totalReviews,
      "createdAt": Timestamp.fromDate(createdAt),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "name": name,
      "price": price,
      "imageUrl": imageUrl,
      "description": description,
      "categoryId": categoryId,
      "featured": featured,
      "stock": stock,
      "brandId": brandId,
      "averageRating": averageRating,
      "totalReviews": totalReviews,
      "createdAt": createdAt.toIso8601String(),
    };
  }
}
