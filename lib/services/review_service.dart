import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewService {
  // --------------------------------------------------------
  // ADD OR EDIT REVIEW (One user = One review)
  // --------------------------------------------------------
  static Future<void> addOrEditReview({
    required String productId,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    final ref = FirebaseFirestore.instance
        .collection("products")
        .doc(productId)
        .collection("reviews")
        .doc(userId); 

    await ref.set({
      "userId": userId,
      "userName": userName,
      "rating": rating,
      "comment": comment,
      "createdAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // --------------------------------------------------------
  // DELETE REVIEW
  // --------------------------------------------------------
  static Future<void> deleteReview({
    required String productId,
    required String userId,
  }) async {
    final ref = FirebaseFirestore.instance
        .collection("products")
        .doc(productId)
        .collection("reviews")
        .doc(userId);

    await ref.delete();
  }

  // --------------------------------------------------------
  // UPDATE PRODUCT AVERAGE RATING
  // --------------------------------------------------------
  static Future<void> updateProductRating(String productId) async {
    final reviewsRef = FirebaseFirestore.instance
        .collection("products")
        .doc(productId)
        .collection("reviews");

    final snap = await reviewsRef.get();

    if (snap.docs.isEmpty) {
      await FirebaseFirestore.instance
          .collection("products")
          .doc(productId)
          .update({
        "averageRating": 0.0,
        "totalReviews": 0,
      });
      return;
    }

    double total = 0;
    for (var doc in snap.docs) {
      total += (doc['rating'] as num).toDouble();
    }

    double avg = total / snap.docs.length;

    await FirebaseFirestore.instance
        .collection("products")
        .doc(productId)
        .update({
      "averageRating": avg,
      "totalReviews": snap.docs.length,
    });
  }
}
