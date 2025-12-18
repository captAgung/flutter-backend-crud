import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'services/api.dart';
import 'screens/splash_screen.dart';
import 'screens/continue_as_screen.dart';
import 'screens/login_screen.dart';
import 'screens/product_list_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/otp_verify_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/manage_users_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/discounts_screen.dart';
import 'routes.dart';

void main() {
  // In debug/dev builds, set the base URL explicitly to the local backend.
  if (kDebugMode) {
    ApiService.setBaseUrl('http://127.0.0.1:3000/api');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Foodia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: const ColorScheme.light(primary: Color(0xFF173763), secondary: Color(0xFF3498DB)),
        primaryColor: const Color(0xFF173763),
        textTheme: Theme.of(context).textTheme.apply(bodyColor: const Color(0xFF2E3B5A)),
      ),
      initialRoute: Routes.splash,
      routes: {
        Routes.splash: (_) => const SplashScreen(),
        Routes.continueAs: (_) => const ContinueAsScreen(),
        '/forgot': (_) => const ForgotPasswordScreen(),
        '/otp': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
          final email = args?['email'] as String? ?? '';
          return OtpVerifyScreen(email: email);
        },
        '/reset': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
          final email = args?['email'] as String? ?? '';
          final otp = args?['otp'] as String? ?? '';
          return ResetPasswordScreen(email: email, otp: otp);
        },
        '/products': (_) => const ProductListScreen(),
        '/profile': (_) => const ProfileScreen(),
        Routes.manageUsers: (_) => const ManageUsersScreen(),
        '/notifications': (_) => const NotificationsScreen(),
        '/discounts': (_) => const DiscountsScreen(),
        // Keep default route mapping to a generic home - we will override via onGenerateRoute when needed
        Routes.home: (_) => const HomeScreen(),
      },
      onGenerateRoute: (settings) {
          debugPrint('onGenerateRoute called: ${settings.name}');
          if (settings.name == Routes.login) {
          final args = settings.arguments as Map<String, dynamic>?;
          final role = args?['role'] as String? ?? 'customer';
          final email = args?['email'] as String?;
          return MaterialPageRoute(builder: (_) => LoginScreen(role: role, email: email));
        }
          if (settings.name == Routes.home) {
            final args = settings.arguments as Map<String, dynamic>?;
            final role = args?['role'] as String? ?? 'customer';
            return MaterialPageRoute(builder: (_) => HomeScreen(role: role));
          }
          debugPrint('onGenerateRoute: Unknown route ${settings.name}');
        return null;
      },
    );
  }
}
// All old demo UI removed — app routes will be created in the screens.
