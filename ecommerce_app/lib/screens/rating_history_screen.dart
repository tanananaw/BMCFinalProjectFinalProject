import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RatingHistoryScreen extends StatefulWidget {
  const RatingHistoryScreen({super.key});

  @override
  State<RatingHistoryScreen> createState() => _RatingHistoryScreenState();
}

class _RatingHistoryScreenState extends State<RatingHistoryScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in to see your rating history.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Rating History'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('ratings')
            .where('userId', isEqualTo: _currentUser!.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // 🔹 Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 🔹 Error state
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          // 🔹 No data
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('You have no rating history.'));
          }

          // 🔹 Debug: print the documents
          final docs = snapshot.data!.docs;
          for (var doc in docs) {
            print('Rating doc: ${doc.id} -> ${doc.data()}');
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              // 🔹 Safely extract fields
              final String productId = data['productId'] ?? 'Unknown';
              final double rating =
              (data['rating'] != null) ? (data['rating'] as num).toDouble() : 0.0;
              final String comment = data['comment'] ?? '';
              final Timestamp? createdAt = data['createdAt'];

              final String dateString = (createdAt != null)
                  ? DateTime.fromMillisecondsSinceEpoch(
                  createdAt.millisecondsSinceEpoch)
                  .toLocal()
                  .toString()
                  : 'Unknown date';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text('Product ID: $productId'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rating: $rating ⭐'),
                      if (comment.isNotEmpty) Text('Comment: $comment'),
                      Text('Date: $dateString'),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
