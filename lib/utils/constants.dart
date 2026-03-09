import '../config/environment.dart';

/// App Constants
/// Contains all constant values used throughout the app
class AppConstants {
  // API Configuration
  // Uses Environment.baseUrl which can be configured via --dart-define

  static String get baseUrl => Environment.baseUrl;

  // API Endpoints
  static const String loginEndpoint = '/auth/login';
  static const String registerEndpoint = '/auth/register';
  static const String logoutEndpoint = '/auth/logout';
  static const String refreshEndpoint = '/auth/refresh';
  static const String profileEndpoint = '/users/profile/me';
  static const String changePasswordEndpoint = '/auth/change-password';
  static const String churchesEndpoint = '/churches';
  static const String questsEndpoint = '/quests';
  static const String announcementsEndpoint = '/announcements';
  static const String contributionsEndpoint = '/contributions';
  static const String notificationsEndpoint = '/notifications';
  static const String activitiesEndpoint = '/activities';

  // Local Storage Keys
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userKey = 'user_data';
  static const String languageKey = 'language';
  static const String themeKey = 'theme';
}
