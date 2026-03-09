import 'package:flutter/material.dart';
import '../pages/splash_screen.dart';
import '../pages/login_page.dart';
import '../pages/register_page.dart';
import '../pages/church_search_page.dart';
import '../pages/my_documents_page.dart';
import '../pages/onboarding_page.dart';
import '../pages/notifications_page.dart';
import '../pages/profile_page.dart';
import '../pages/user_details_page.dart';
import '../pages/profile_settings_page.dart';
import '../pages/change_password_page.dart';
import '../pages/admin_webview_page.dart';
import '../components/bottom_nav_example.dart';

/// App route names
class AppRoutes {
  // Public routes (no auth required)
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String onboarding = '/onboarding';

  // Protected routes (auth required)
  static const String home = '/home';
  static const String churchSearch = '/church-search';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String userDetails = '/user-details';
  static const String profileSettings = '/profile-settings';
  static const String changePassword = '/change-password';
  static const String myDocuments = '/my-documents';
  static const String adminWebView = '/admin-webview';

  // Routes with complex parameters (use Navigator.push with arguments)
  // These are kept as MaterialPageRoute in the calling code for now
  // Examples: church details, announcements, quests, contributions
}

/// Route configuration with centralized route definitions
class RouteConfig {
  /// Get all app routes (simple routes without parameters)
  static Map<String, WidgetBuilder> getRoutes() {
    return {
      AppRoutes.splash: (context) => const SplashScreen(),
      AppRoutes.login: (context) => const LoginPage(),
      AppRoutes.register: (context) => const RegisterPage(),
      AppRoutes.onboarding: (context) => const OnboardingPage(),
      AppRoutes.home: (context) => const BottomNavExample(),
      AppRoutes.churchSearch: (context) => const ChurchSearchPage(),
      AppRoutes.notifications: (context) => const NotificationsPage(),
      AppRoutes.profile: (context) => const ProfilePage(),
      AppRoutes.userDetails: (context) => const UserDetailsPage(),
      AppRoutes.profileSettings: (context) => const ProfileSettingsPage(),
      AppRoutes.changePassword: (context) => const ChangePasswordPage(),
      AppRoutes.myDocuments: (context) => const MyDocumentsPage(),
      AppRoutes.adminWebView: (context) => const AdminWebViewPage(),
    };
  }
}
