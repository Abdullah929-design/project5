import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationServices {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  // Initialize notifications
  Future<void> init() async {
    await _setupPushNotifications();
    await setupFlutterNotifications();
    await _handleInitialMessage();
    await _handleForegroundMessages();
  }

  // Request permissions and get FCM token
  Future<void> _setupPushNotifications() async {
    await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    final fcmToken = await _firebaseMessaging.getToken();
    print('FCM Token: $fcmToken');

    // You might want to save this token to your database for sending targeted notifications
  }

  // Setup local notifications
  Future<void> setupFlutterNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
    InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
      },
    );
  }

  // Handle initial message when app is launched from terminated state
  Future<void> _handleInitialMessage() async {
    RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }
  }

  // Handle foreground messages
  Future<void> _handleForegroundMessages() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      showNotification(message);
    });
  }

  // Show notification
  void showNotification(RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      _flutterLocalNotificationsPlugin.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'task_app_channel', // channel id
            'Task App Notifications', // channel name
            channelDescription: 'This channel is used for Task App notifications',
            importance: Importance.max,
            priority: Priority.high,
            icon: android.smallIcon,
          ),
        ),
      );
    }
  }

  // Show welcome notification
  void showWelcomeNotification() {
    _flutterLocalNotificationsPlugin.show(
      0,
      'Welcome to Task App!',
      'You have successfully logged in.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_app_channel',
          'Task App Notifications',
          channelDescription: 'This channel is used for Task App notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  // Handle message (for navigation when notification is tapped)
  void _handleMessage(RemoteMessage message) {
    // You can add navigation logic here based on the message data
    print('Message data: ${message.data}');
  }
}