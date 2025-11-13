import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProductRatingScreen extends StatefulWidget {
  final String productId;
  final String productName;

  const ProductRatingScreen({
    super.key,
    required this.productId,
    required this.productName,
  });

  @override
  State<ProductRatingScreen> createState() => _ProductRatingScreenState();
}

class _ProductRatingScreenState extends State<ProductRatingScreen> {
  int _selectedRating = 0;
  final TextEditingController _reviewController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submitRating() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a rating")),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final ratingRef = FirebaseFirestore.instance.collection('ratings').doc();
      await ratingRef.set({
        'userId': user.uid,
        'productId': widget.productId,
        'rating': _selectedRating,
        'review': _reviewController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _updateProductAverage(widget.productId);

      final productDoc = await FirebaseFirestore.instance
          .collection('products')
          .doc(widget.productId)
          .get();

      if (productDoc.exists) {
        final productData = productDoc.data()!;
        final sellerId = productData['sellerId'] ?? '';

        if (sellerId.isNotEmpty && sellerId != user.uid) {
          await _createNotificationForSeller(
            sellerId,
            user.displayName ?? 'A user',
            widget.productName,
            _selectedRating,
          );
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Rating submitted successfully!")),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }

    setState(() => _isSubmitting = false);
  }

  Future<void> _createNotificationForSeller(
      String sellerId,
      String raterName,
      String productName,
      int rating,
      ) async {
    final stars = "★" * rating + "☆" * (5 - rating);
    final body = "$raterName rated '$productName' $stars";

    await FirebaseFirestore.instance.collection('notifications').add({
      'userId': sellerId,
      'title': 'New Rating Received',
      'body': body,
      'productId': widget.productId,
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
    });
  }

  Future<void> _updateProductAverage(String productId) async {
    final ratingsSnapshot = await FirebaseFirestore.instance
        .collection('ratings')
        .where('productId', isEqualTo: productId)
        .get();

    if (ratingsSnapshot.docs.isEmpty) return;

    double total = 0;
    for (final doc in ratingsSnapshot.docs) {
      total += (doc['rating'] as num).toDouble();
    }

    final avgRating = total / ratingsSnapshot.docs.length;

    await FirebaseFirestore.instance.collection('products').doc(productId).update({
      'avgRating': avgRating,
      'totalRatings': ratingsSnapshot.docs.length,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Rate ${widget.productName}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'How would you rate this product?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starIndex = index + 1;
                return IconButton(
                  icon: Icon(
                    Icons.star,
                    color: _selectedRating >= starIndex
                        ? Colors.orange
                        : Colors.grey,
                    size: 40,
                  ),
                  onPressed: () {
                    setState(() => _selectedRating = starIndex);
                  },
                );
              }),
            ),
            TextField(
              controller: _reviewController,
              decoration: const InputDecoration(
                labelText: "Write a review (optional)",
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            _isSubmitting
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
              icon: const Icon(Icons.send),
              label: const Text("Submit Rating"),
              onPressed: _submitRating,
            ),
          ],
        ),
      ),
    );
  }
}
