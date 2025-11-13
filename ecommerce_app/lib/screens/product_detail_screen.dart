import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> productData;
  final String productID;

  const ProductDetailScreen({
    super.key,
    required this.productData,
    required this.productID,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  int _selectedRating = 0;
  bool _isSubmittingRating = false;
  final TextEditingController _reviewController = TextEditingController();

  final _currencyFormatter = NumberFormat.currency(
    locale: 'en_PH',
    symbol: '₱',
  );

  void _incrementQuantity() => setState(() => _quantity++);
  void _decrementQuantity() {
    if (_quantity > 1) setState(() => _quantity--);
  }

  Future<void> _submitRating() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You must be logged in to rate this product.")),
      );
      return;
    }
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a star rating first.")),
      );
      return;
    }

    setState(() => _isSubmittingRating = true);
    try {
      final ratingData = {
        'userId': user.uid,
        'productId': widget.productID,
        'rating': _selectedRating,
        'review': _reviewController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('ratings').add(ratingData);
      await _updateProductAverage();
      await _createSellerNotification();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Thank you for rating this product!")),
      );

      setState(() {
        _selectedRating = 0;
        _reviewController.clear();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error submitting rating: $e")),
      );
    }

    setState(() => _isSubmittingRating = false);
  }

  Future<void> _updateProductAverage() async {
    final ratingsSnapshot = await FirebaseFirestore.instance
        .collection('ratings')
        .where('productId', isEqualTo: widget.productID)
        .get();

    if (ratingsSnapshot.docs.isEmpty) return;

    double total = 0;
    for (final doc in ratingsSnapshot.docs) {
      total += (doc['rating'] as num).toDouble();
    }

    final avgRating = total / ratingsSnapshot.docs.length;

    await FirebaseFirestore.instance
        .collection('products')
        .doc(widget.productID)
        .update({
      'avgRating': avgRating,
      'totalRatings': ratingsSnapshot.docs.length,
    });
  }

  Future<void> _createSellerNotification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final productDoc = await FirebaseFirestore.instance
        .collection('products')
        .doc(widget.productID)
        .get();

    if (!productDoc.exists) return;

    final productData = productDoc.data()!;
    final sellerId = productData['sellerId'] ?? '';

    if (sellerId.isNotEmpty && sellerId != user.uid) {
      final stars = "★" * _selectedRating + "☆" * (5 - _selectedRating);

      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': sellerId,
        'title': 'New Product Rating',
        'body': '${user.displayName ?? "A user"} rated "${productData['name']}" $stars',
        'productId': widget.productID,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.productData['name'];
    final description = widget.productData['description'];
    final imageUrl = widget.productData['imageUrl'];
    final price = (widget.productData['price'] as num).toDouble();

    final cart = Provider.of<CartProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 🖼 Product Image
            Image.network(
              imageUrl,
              height: 300,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 300,
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image, size: 100, color: Colors.grey),
              ),
            ),

            // 📄 Product Details Section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ₱ Price
                  Text(
                    _currencyFormatter.format(price),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),

                  const SizedBox(height: 16),
                  const Divider(thickness: 1),
                  const SizedBox(height: 16),

                  // Description
                  Text(
                    'About this item',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),

                  const SizedBox(height: 30),

                  // ⭐ Rating Section
                  const Text(
                    "Rate this product:",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starIndex = index + 1;
                      return IconButton(
                        icon: Icon(
                          Icons.star,
                          size: 36,
                          color: _selectedRating >= starIndex
                              ? Colors.orange
                              : Colors.grey,
                        ),
                        onPressed: () => setState(() => _selectedRating = starIndex),
                      );
                    }),
                  ),

                  TextField(
                    controller: _reviewController,
                    decoration: const InputDecoration(
                      labelText: "Write a short review (optional)",
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),

                  _isSubmittingRating
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton.icon(
                    onPressed: _submitRating,
                    icon: const Icon(Icons.star),
                    label: const Text("Submit Rating"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 🧮 Quantity Selector
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        icon: const Icon(Icons.remove),
                        onPressed: _decrementQuantity,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          '$_quantity',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton.filled(
                        icon: const Icon(Icons.add),
                        onPressed: _incrementQuantity,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 🛒 Add to Cart Button
                  ElevatedButton.icon(
                    onPressed: () {
                      cart.addItem(widget.productID, name, price, _quantity);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added $_quantity × $name to your cart!'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: const Text('Add to Cart'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
