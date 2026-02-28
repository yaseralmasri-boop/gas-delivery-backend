import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/socket_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/user/customer_home_screen.dart';
// 1. تعديل المسار ليتوافق مع مجلداتك (provider بدلاً من driver)
import 'screens/provider/dashboard_screen.dart';
import 'services/notification_service.dart';
import 'models/user_model.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("جاء إشعار في الخلفية: ${message.messageId}");
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Firebase
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint("Firebase Error: $e ⚠️");
  }

  // تحميل ملف الـ .env
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Warning: .env file not found. ⚠️");
  }

  // تهيئة خدمة الإشعارات
  final notificationService = NotificationService();
  await notificationService.init();

  // فحص التوكن
  final authProvider = AuthProvider();
  await authProvider.tryAutoLogin();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => SocketProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (ctx, auth, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Uber Gas App',
          themeMode: ThemeMode.dark,
          theme: AppTheme.darkTheme,
          darkTheme: AppTheme.darkTheme,
          home: auth.isLoggedIn
              ? _getHome(auth.user) // ببعث الـ Map اللي موجودة في الـ Provider
              : const LoginScreen(),
        );
      },
    );
  }

  // 2. تعديل الدالة لتقبل Map وتحوله لـ UserModel عشان يختفي خطأ الـ Argument Type
  Widget _getHome(dynamic userData) {
    if (userData == null) return const LoginScreen();

    // تحويل البيانات من Map إلى الموديل تبعنا
    final user = UserModel.fromJson(userData);

    // توزيع الأدوار (Roles)
    if (user.role == 'DRIVER' || user.role == 'PROVIDER') {
      return DashboardScreen(provider: user);
    } else {
      return CustomerHomeScreen(user: user);
    }
  }
}
