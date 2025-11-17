import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_page.dart';
import 'screens/signup_page.dart';
import 'screens/home_page.dart';
import 'screens/add_task_page.dart';
import 'screens/notification.dart';
import 'screens/edit_task_page.dart';
import 'screens/edit_file_page.dart' show EditUploadPage;
import 'screens/forgot_password.dart';
import 'screens/notification_detail_screen.dart';
import 'screens/Scanner_Screen.dart';
import 'screens/upload_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase for demo mode
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // If Firebase initialization fails, continue anyway for UI demo
    print('Firebase initialization error (demo mode): $e');
  }
  
  runApp(const DemoApp());
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'UI Demo - Task App',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      home: const PageMenu(),
      routes: {
        '/login': (_) => LoginPage(),
        '/signup': (_) => SignupPage(),
        '/home': (_) => const HomePage(),
        '/add-task': (_) => AddTaskPage(),
        '/notification': (_) => const NotificationScreen(),
        '/edit-task': (_) => EditTaskPage(
          taskId: 'demo-task-id',
          currentTitle: 'Demo Task Title',
        ),
        '/edit-file': (_) => const EditUploadPage(
          docId: 'demo-doc-id',
          currentText: 'Demo text content for editing',
        ),
        '/forgot-password': (_) => ForgotPasswordPage(),
        '/notification-detail': (_) => const NotificationDetailScreen(
          title: 'Demo Notification',
          body: 'This is a demo notification detail screen.',
        ),
        '/scanner': (_) => const Scanner(),
        '/upload': (_) => const UploadPage(),
      },
    );
  }
}

class PageMenu extends StatelessWidget {
  const PageMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final pages = [
      {'name': 'Login Page', 'route': '/login', 'icon': Icons.login},
      {'name': 'Signup Page', 'route': '/signup', 'icon': Icons.person_add},
      {'name': 'Home Page', 'route': '/home', 'icon': Icons.home},
      {'name': 'Add Task Page', 'route': '/add-task', 'icon': Icons.add_task},
      {'name': 'Notification Page', 'route': '/notification', 'icon': Icons.notifications},
      {'name': 'Edit Task Page', 'route': '/edit-task', 'icon': Icons.edit},
      {'name': 'Edit File Page', 'route': '/edit-file', 'icon': Icons.edit_document},
      {'name': 'Forgot Password', 'route': '/forgot-password', 'icon': Icons.lock_reset},
      {'name': 'Notification Detail', 'route': '/notification-detail', 'icon': Icons.notification_important},
      {'name': 'Scanner Screen', 'route': '/scanner', 'icon': Icons.document_scanner},
      {'name': 'Upload Page', 'route': '/upload', 'icon': Icons.upload},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('UI Demo - All Pages', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: pages.length,
        itemBuilder: (context, index) {
          final page = pages[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  page['icon'] as IconData,
                  color: Colors.deepPurple,
                ),
              ),
              title: Text(
                page['name'] as String,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pushNamed(context, page['route'] as String);
              },
            ),
          );
        },
      ),
    );
  }
}

