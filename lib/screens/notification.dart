import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'home_page.dart';
import 'notification_detail_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationScreen extends StatefulWidget {
  final Function(bool)? onNotificationRead;

  const NotificationScreen({
    super.key,
    this.onNotificationRead,
  });

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> notifications = [];
  bool isLoading = true;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  bool _isHandlingMessage = false;

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      String? token = await _firebaseMessaging.getToken();
      print("Current FCM Token: $token");

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final storedToken = userDoc.data()?['fcmToken'];

      if (token != null && token != storedToken) {
        await _firestore.collection('users').doc(user.uid).update({
          'fcmToken': token,
          'tokenUpdatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print("Error updating FCM token: $e");
    }

    await _loadNotifications();
    await _setupFirebaseMessaging();
  }

  Future<void> _loadNotifications() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .get();

      final uniqueNotifications = <String, Map<String, dynamic>>{};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final id = data['messageId'] ?? doc.id;
        if (!uniqueNotifications.containsKey(id)) {
          data['id'] = doc.id;
          uniqueNotifications[id] = data;
        }
      }

      setState(() {
        notifications = uniqueNotifications.values.toList();
        isLoading = false;
      });

      await _markAllAsRead();
      widget.onNotificationRead?.call(true);
    } catch (e) {
      print("Error loading notifications: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _setupFirebaseMessaging() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Foreground message received');
      if (!_isHandlingMessage) {
        _isHandlingMessage = true;
        _handleIncomingMessage(message).then((_) {
          _isHandlingMessage = false;
        });
      }
    });

    RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null && !_isHandlingMessage) {
      print('Initial message detected');
      _isHandlingMessage = true;
      await _handleIncomingMessage(initialMessage);
      _isHandlingMessage = false;
    }

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('App opened from background via notification');
      if (!_isHandlingMessage) {
        _isHandlingMessage = true;
        _handleIncomingMessage(message).then((_) {
          _isHandlingMessage = false;
        });
      }
    });
  }

  Future<void> _handleIncomingMessage(RemoteMessage message) async {
    if (message.notification == null) return;

    final user = _auth.currentUser;
    if (user == null) return;

    final notificationId = message.messageId ??
        '${message.sentTime?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch}';

    final docRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .doc(notificationId);

    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'title': message.notification?.title ?? 'Notification',
        'body': message.notification?.body ?? 'No content',
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'imageUrl': message.notification?.android?.imageUrl ??
            message.notification?.apple?.imageUrl,
        'messageId': notificationId,
      });
    }

    if (mounted) {
      await _loadNotifications();
    }
  }

  Future<void> _deleteAllNotifications() async {
    final user = _auth.currentUser;
    if (user == null || notifications.isEmpty) return;

    try {
      setState(() {
        isLoading = true;
      });

      final querySnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .get();

      final batch = _firestore.batch();
      for (var doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      await _loadNotifications();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications deleted')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete notifications')),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    final unreadNotifications = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .get();

    for (var doc in unreadNotifications.docs) {
      batch.update(doc.reference, {'read': true});
    }

    await batch.commit();
  }

  Future<void> _markAsRead(String? docId) async {
    if (docId == null) return;
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .doc(docId)
        .update({'read': true});
  }

  void _navigateToDetailScreen(Map<String, dynamic> notification) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NotificationDetailScreen(
          title: notification['title'] ?? 'Notification',
          body: notification['body'] ?? 'No content available',
          imageUrl: notification['imageUrl'],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        title: const Text(
          "Notifications",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever),
              tooltip: 'Delete all notifications',
              onPressed: () => _showDeleteConfirmationDialog(),
            ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: notifications.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "No notifications yet",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final notification = notifications[index];
                final isUnread = notification['read'] == false;

                return Container(
                  color: isUnread ? Colors.grey[100] : null,
                  child: ListTile(
                    title: Text(
                      notification['title'] ?? 'Notification',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isUnread ? Colors.blue : Colors.black,
                      ),
                    ),
                    subtitle: Text(
                      notification['body'] ?? 'No content available',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: isUnread
                        ? const Icon(Icons.circle,
                        color: Colors.red, size: 10)
                        : null,
                    onTap: () {
                      _navigateToDetailScreen(notification);
                      if (isUnread) {
                        _markAsRead(notification['id']);
                      }
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const HomePage()),
                  );
                },
                child: const Text("Proceed to Homepage"),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete all notifications'),
          content: const Text('Are you sure you want to delete all notifications?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteAllNotifications();
              },
            ),
          ],
        );
      },
    );
  }
}