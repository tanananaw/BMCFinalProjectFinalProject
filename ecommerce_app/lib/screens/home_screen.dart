import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/screens/admin_panel_screen.dart';
import 'package:ecommerce_app/widgets/product_card.dart';
import 'package:ecommerce_app/screens/product_detail_screen.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/cart_screen.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_app/screens/order_history_screen.dart';
import 'package:ecommerce_app/screens/profile_screen.dart';
import 'package:ecommerce_app/widgets/notifications_icon.dart';
import 'package:ecommerce_app/screens/rating_history_screen.dart';
import 'package:ecommerce_app/screens/chat_screen.dart'; 
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  String _userRole = 'user';
  bool _isDarkMode = false;
  int _currentIndex = 0;

  final currencyFormatter = NumberFormat.currency(
    locale: 'en_PH',
    symbol: '₱',
  );

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    if (_currentUser == null) return;
    try {
      final doc =
      await _firestore.collection('users').doc(_currentUser!.uid).get();
      if (doc.exists && doc.data() != null) {
        setState(() {
          _userRole = doc.data()!['role'];
        });
      }
    } catch (e) {
      print("Error fetching user role: $e");
    }
  }

  Future<void> _toggleFavorite(String productId, bool isFavorite) async {
    if (_currentUser == null) return;
    final userFavorites = _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .collection('favorites');
    if (isFavorite) {
      await userFavorites.doc(productId).delete();
    } else {
      await userFavorites
          .doc(productId)
          .set({'addedAt': FieldValue.serverTimestamp()});
    }
  }

  Widget _buildProductGrid() {
    final screenWidth = MediaQuery.of(context).size.width;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('products')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('No products available. Please check back later.'),
          );
        }

        final products = snapshot.data!.docs;

        return GridView.builder(
          padding: const EdgeInsets.all(10.0),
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

            return StreamBuilder<DocumentSnapshot>(
              stream: _firestore
                  .collection('users')
                  .doc(_currentUser!.uid)
                  .collection('favorites')
                  .doc(productId)
                  .snapshots(),
              builder: (context, favSnapshot) {
                bool isFavorite =
                    favSnapshot.hasData && favSnapshot.data!.exists;

                return ProductCard(
                  productName: productData['name'] ?? '',
                  price: (productData['price'] ?? 0).toDouble(),
                  imageUrl: productData['imageUrl'] ?? '',
                  avgRating: (productData['avgRating'] ?? 0.0).toDouble(),
                  totalRatings: productData['totalRatings'] ?? 0,
                  isFavorite: isFavorite,
                  onFavoriteToggle: () =>
                      _toggleFavorite(productId, isFavorite),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProductDetailScreen(
                          productData: productData,
                          productID: productDoc.id,
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildFavoritesGrid() {
    final screenWidth = MediaQuery.of(context).size.width;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .collection('favorites')
          .orderBy('addedAt', descending: true)
          .snapshots(),
      builder: (context, favSnapshot) {
        if (favSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (favSnapshot.hasError) {
          return Center(child: Text('Error: ${favSnapshot.error}'));
        }
        if (!favSnapshot.hasData || favSnapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('No favorites added yet.'),
          );
        }

        final favoriteDocs = favSnapshot.data!.docs;

        return StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('products')
              .where(FieldPath.documentId,
              whereIn: favoriteDocs.map((doc) => doc.id).toList())
              .snapshots(),
          builder: (context, productsSnapshot) {
            if (productsSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (productsSnapshot.hasError) {
              return Center(child: Text('Error: ${productsSnapshot.error}'));
            }
            if (!productsSnapshot.hasData ||
                productsSnapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No favorite products found.'));
            }

            final products = productsSnapshot.data!.docs;

            return GridView.builder(
              padding: const EdgeInsets.all(10.0),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio:
                (screenWidth / 2) / ((screenWidth / 2) + 120),
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final productDoc = products[index];
                final productData =
                productDoc.data() as Map<String, dynamic>;
                final productId = productDoc.id;

                return StreamBuilder<DocumentSnapshot>(
                  stream: _firestore
                      .collection('users')
                      .doc(_currentUser!.uid)
                      .collection('favorites')
                      .doc(productId)
                      .snapshots(),
                  builder: (context, isFavSnapshot) {
                    bool isFavorite = isFavSnapshot.hasData &&
                        isFavSnapshot.data!.exists;

                    return ProductCard(
                      productName: productData['name'] ?? '',
                      price: (productData['price'] ?? 0).toDouble(),
                      imageUrl: productData['imageUrl'] ?? '',
                      avgRating:
                      (productData['avgRating'] ?? 0.0).toDouble(),
                      totalRatings: productData['totalRatings'] ?? 0,
                      isFavorite: isFavorite,
                      onFavoriteToggle: () =>
                          _toggleFavorite(productId, isFavorite),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(
                              productData: productData,
                              productID: productDoc.id,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _buildProductGrid(),
      _buildFavoritesGrid(),
      const ProfileScreen(),
    ];

    return MaterialApp(
      theme: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),
              tooltip: 'Toggle Dark Mode',
              onPressed: () =>
                  setState(() => _isDarkMode = !_isDarkMode),
            ),
            Consumer<CartProvider>(
              builder: (context, cart, child) {
                return Badge(
                  label: Text(cart.itemCount.toString()),
                  isLabelVisible: cart.itemCount > 0,
                  child: IconButton(
                    icon: const Icon(Icons.shopping_cart),
                    tooltip: 'View Cart',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const CartScreen()
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const NotificationIcon(),
            IconButton(
              icon: const Icon(Icons.star),
              tooltip: 'My Ratings',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const RatingHistoryScreen()
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.receipt_long),
              tooltip: 'My Orders',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const OrderHistoryScreen()
                  ),
                );
              },
            ),

            if (_userRole != 'admin')
              IconButton(
                icon: const Icon(Icons.support_agent),
                tooltip: 'Contact Admin',
                onPressed: () {
                  final currentUser = FirebaseAuth.instance.currentUser;
                  if (currentUser == null) return;

                  final chatRoomId = currentUser.uid;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ContactAdminAnimationScreen(
                        chatRoomId: chatRoomId,
                        userName: currentUser.email ?? 'User',
                      ),
                    ),
                  );
                },
              ),

            if (_userRole == 'admin') ...[
              IconButton(
                icon: const Icon(Icons.admin_panel_settings),
                tooltip: 'Admin Panel',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const AdminPanelScreen()),
                  );
                },
              ),
            ],
            IconButton(
              icon: const Icon(Icons.person),
              tooltip: 'My Profile',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const ProfileScreen()),
                );
              },
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: Colors.black45,
              padding: const EdgeInsets.symmetric(
                  vertical: 12.0, horizontal: 16.0),
              child: const Text(
                "TJ's Fitness Supplement Store",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontStyle: FontStyle.italic,
                  color: Colors.white,
                ),
                textAlign: TextAlign.left,
              ),
            ),
            Expanded(child: tabs[_currentIndex]),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite),
              label: 'Favorites',
            ),
          ],
        ),
      ),
    );
  }
}
