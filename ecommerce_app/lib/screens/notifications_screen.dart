import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();

    // Show intro animation for 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  // Handle back button press
  Future<bool> _onWillPop() async {
    setState(() {
      _isExiting = true;
    });

    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      Navigator.of(context).pop();
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in to see your notifications.'),
        ),
      );
    }

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          automaticallyImplyLeading: !_isExiting,
        ),
        body: Stack(
          children: [
            // Fade transition between loading and content
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: _isLoading
                  ? Center(
                key: const ValueKey('loading'),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    SizedBox(
                      height: 60,
                      width: 60,
                      child: CircularProgressIndicator(
                        strokeWidth: 5,
                        valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      "This is the notifications",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              )
                  : StreamBuilder<QuerySnapshot>(
                key: const ValueKey('content'),
                stream: FirebaseFirestore.instance
                    .collection('notifications')
                    .where('userId', isEqualTo: user.uid)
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
                        child: Text('You have no notifications.'));
                  }

                  final notifications = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notifDoc = notifications[index];
                      final notifData =
                      notifDoc.data() as Map<String, dynamic>;

                      final title = notifData['title'] ?? 'No title';
                      final body = notifData['body'] ?? '';
                      final isRead = notifData['isRead'] ?? false;
                      final orderId = notifData['orderId']; // 👈 Make sure this field exists

                      // ✅ If there's an associated order, listen for its status
                      if (orderId != null) {
                        return StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('orders')
                              .doc(orderId)
                              .snapshots(),
                          builder: (context, orderSnapshot) {
                            String orderStatus = 'Unknown';
                            if (orderSnapshot.hasData &&
                                orderSnapshot.data!.data() != null) {
                              final orderData = orderSnapshot.data!.data()
                              as Map<String, dynamic>;
                              orderStatus = orderData['status'] ?? 'Unknown';
                            }

                            return ListTile(
                              leading: Icon(
                                isRead
                                    ? Icons.notifications_none
                                    : Icons.notifications_active,
                                color:
                                isRead ? Colors.grey : Colors.blueAccent,
                              ),
                              title: Text(title),
                              subtitle: Text(
                                'Order Status: $orderStatus\n$body',
                              ),
                              trailing: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey),
                              ),
                              onTap: () {
                                notifDoc.reference.update({'isRead': true});
                              },
                            );
                          },
                        );
                      }

                      // ✅ If no orderId, just show notification normally
                      return ListTile(
                        leading: Icon(
                          isRead
                              ? Icons.notifications_none
                              : Icons.notifications_active,
                          color: isRead ? Colors.grey : Colors.blueAccent,
                        ),
                        title: Text(title),
                        subtitle: Text(body),
                        trailing: Text(
                          '${index + 1}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey),
                        ),
                        onTap: () {
                          notifDoc.reference.update({'isRead': true});
                        },
                      );
                    },
                  );
                },
              ),
            ),

            // Overlay when user presses "back"
            if (_isExiting)
              Container(
                color: Colors.black.withOpacity(0.6),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: CircularProgressIndicator(
                          strokeWidth: 5,
                          valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      SizedBox(height: 20),
                      Text(
                        "Going to Home Screen, Please wait...",
                        style: TextStyle(
                          color: Colors.white24,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
