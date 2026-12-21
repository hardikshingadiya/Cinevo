import 'package:cinevo/controllers/favorites_controller.dart';
import 'package:cinevo/controllers/reviews_controller.dart';
import 'package:cinevo/controllers/theme_controller.dart';
import 'package:cinevo/screens/home/home_screen.dart';
import 'package:cinevo/screens/signup/signup_screen.dart';
import 'package:cinevo/services/auth_service.dart';
import 'package:cinevo/services/notification_service.dart';
import 'package:cinevo/utils/app_colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService.instance.init();
  await NotificationService.instance.syncWeeklyDiscoveryReminder();

  final themeController = Get.put(ThemeController());
  await themeController.init();

  final favoritesController = Get.put(FavoritesController());
  await favoritesController.init();

  final reviewsController = Get.put(ReviewsController());
  await reviewsController.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    return Obx(
      () => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Cinevo',
        theme: themeController.materialTheme,
        home: const AuthGate(),
      ),
    );
  }
}

/// Listens to Firebase Auth state so signed-in users land directly on HomeScreen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.backgroundDark,
            body: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          return const HomeScreen();
        }

        return const SignupScreen();
      },
    );
  }
}
