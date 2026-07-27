import 'package:flutter/material.dart';
import '../services/review_service.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class AddReviewSheet extends StatefulWidget {
  final BuildContext parentContext;
  final String productId;
  final String userId;
  final String userName;

  final int? existingRating;
  final String? existingComment;

  const AddReviewSheet({
    super.key,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.parentContext,
    this.existingRating,
    this.existingComment,
  });

  @override
  State<AddReviewSheet> createState() => _AddReviewSheetState();
}

class _AddReviewSheetState extends State<AddReviewSheet> {
  late double rating;
  late TextEditingController commentController;
  bool isSubmitting = false;

  final List<String> ratingLabels = [
    "Terrible",
    "Bad",
    "Average",
    "Good",
    "Excellent"
  ];

  @override
  void initState() {
    super.initState();
    rating = widget.existingRating?.toDouble() ?? 5.0;
    commentController =
        TextEditingController(text: widget.existingComment ?? "");
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (isSubmitting) return;

    final text = commentController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please write a review before submitting."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Check for changes
    if (widget.existingRating != null &&
        widget.existingRating!.toDouble() == rating &&
        (widget.existingComment ?? "").trim() == text) {
      Navigator.pop(context); // Just close if no changes
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await ReviewService.addOrEditReview(
        productId: widget.productId,
        userId: widget.userId,
        userName: widget.userName,
        rating: rating,
        comment: text,
      );

      await ReviewService.updateProductRating(widget.productId);

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error submitting review: $e"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ensure the sheet respects the keyboard
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.existingRating != null ? "Edit Review" : "Write a Review",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // Star Rating
          Center(
            child: Column(
              children: [
                Text(
                  ratingLabels[(rating.toInt() - 1).clamp(0, 4)],
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.amber[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final starIndex = index + 1;
                    return GestureDetector(
                      onTap: () => setState(() => rating = starIndex.toDouble()),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          starIndex <= rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: Colors.amber,
                          size: 40,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Comment Input
          TextField(
            controller: commentController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: "Share your experience with this product...",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue, width: 2),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
          ),
          const SizedBox(height: 24),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: isSubmitting ? null : _submitReview,
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      widget.existingRating != null
                          ? "Update Review"
                          : "Submit Review",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
