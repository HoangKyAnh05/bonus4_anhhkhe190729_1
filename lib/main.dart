import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'screens/auth_screen.dart';

// ─────────────────────────────────────────────
// Background message handler (phải là top-level function)
// ─────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey:            "AIzaSy-REPLACE-WITH-YOUR-API-KEY",
      appId:             "1:000000000000:android:REPLACE-WITH-APP-ID",
      messagingSenderId: "000000000000",
      projectId:         "your-project-id",
      storageBucket:     "your-project-id.appspot.com",
    ),
  );
  debugPrint("📩 Background message: ${message.notification?.title}");
}

// ─────────────────────────────────────────────
// Entry point
// ─────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo Firebase với config lấy từ Firebase Console
  // Project Settings → Your apps → chọn app → copy từng trường
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey:            "AIzaSy-REPLACE-WITH-YOUR-API-KEY",
      appId:             "1:000000000000:android:REPLACE-WITH-APP-ID",
      messagingSenderId: "000000000000",
      projectId:         "your-project-id",
      storageBucket:     "your-project-id.appspot.com",
    ),
  );

  // Đăng ký handler nhận notification khi app ở background/terminated
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

// ─────────────────────────────────────────────
// Root widget
// ─────────────────────────────────────────────
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firebase Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const AuthScreen(),
    );
  }
}