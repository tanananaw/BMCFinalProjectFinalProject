import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:ecommerce_app/widgets/product_card.dart';
import 'package:ecommerce_app/screens/product_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final currencyFormatter = NumberFormat.currency(locale: 'en_PH', symbol: '₱');
    final screenWidth = MediaQuery.of(context).size.width;

    if (currentUser == null) {
      return const Center(child: Text("Please log in to view favorites."));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('favorites') // Changed to 'favorites' to match previous code
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No favorite products yet.'));
        }

        final favoriteDocs = snapshot.data!.docs;

        return StreamBuilder<QuerySnapshot>(
          stream: firestore
              .collection('products')
              .where(FieldPath.documentId,
              whereIn: favoriteDocs.map((doc) => doc.id).toList())
              .snapshots(),
          builder: (context, productsSnapshot) {
            if (productsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!productsSnapshot.hasData || productsSnapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No favorite products found.'));
            }

            final products = productsSnapshot.data!.docs;

            return GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: (screenWidth / 2) / ((screenWidth / 2) + 120),
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final productDoc = products[index];
                final productData = productDoc.data() as Map<String, dynamic>;
                final productId = productDoc.id;

                return ProductCard(
                  productName: productData['name'] ?? '',
                  price: (productData['price'] ?? 0).toDouble(),
                  imageUrl: productData['imageUrl'] ?? '',
                  avgRating: (productData['avgRating'] ?? 0.0).toDouble(),
                  totalRatings: productData['totalRatings'] ?? 0,
                  isFavorite: true, // all items here are favorites
                  onFavoriteToggle: () async {
                    await firestore
                        .collection('users')
                        .doc(currentUser.uid)
                        .collection('favorites')
                        .doc(productId)
                        .delete();
                  },
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(
                        productData: productData,
                        productID: productId,
                      ),
                    ));
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
