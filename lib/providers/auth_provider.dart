import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/secure_storage_service.dart';
import '../services/cache_service.dart';
import '../services/onesignal_service.dart';

/// Authentication State Provider
/// Manages user authentication state across the app
/// This is the single source of truth for authentication state
class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final SecureStorageService _storage = SecureStorageService();
  final CacheService _cacheService = CacheService();

  bool _isAuthenticated = false;
  bool _isLoading = true;
  Map<String, dynamic>? _user;
  String? _errorMessage;
  String? _accessToken;
  String? _refreshToken;

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  Map<String, dynamic>? get user => _user;
  String? get errorMessage => _errorMessage;
  String? get accessToken => _accessToken;

  /// Initialize authentication state
  /// Checks for stored tokens and validates session
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Load tokens from secure storage
      _accessToken = await _storage.getAccessToken();
      _refreshToken = await _storage.getRefreshToken();

      debugPrint(
        ' Auth init: accessToken=${_accessToken != null ? "EXISTS" : "NULL"}, refreshToken=${_refreshToken != null ? "EXISTS" : "NULL"}',
      );

      if (_accessToken != null && _refreshToken != null) {
        // Tokens exist in storage
        debugPrint(' Tokens found in storage');

        // Update ApiService with tokens (Dio will use them automatically)
        await _apiService.setTokens(_accessToken!, _refreshToken!);

        // Try to fetch user profile to validate session
        debugPrint(' Fetching user profile to validate session...');
        final response = await _apiService.getProfile();

        if (response['success']) {
          debugPrint(' Profile fetch successful, user is authenticated');
          _isAuthenticated = true;
          _user = response['data'];

          // Save fresh user data to storage and cache
          await _storage.saveUserData(json.encode(_user));
          await _cacheService.cacheUserData(_user!);

          // Register OneSignal player ID if user is authenticated
          OneSignalService().initializeAndRegister();
        } else if (response['needsLogin'] == true ||
            response['statusCode'] == 401) {
          // If we get 401 here, it means DioClient already tried to refresh and failed
          // No need to retry, just clear auth data and redirect to login
          debugPrint(
            'Session validation failed (DioClient refresh already attempted)',
          );
          debugPrint('User needs to login again');
          await _clearAuthData();
        } else {
          // Other errors (network, server down, etc.) - try to use cached data
          debugPrint(
            ' Profile fetch failed with status ${response['statusCode']}, loading cached data',
          );

          // Try cache service first (faster), then secure storage
          final cachedEntry = _cacheService.getCachedUserData();
          if (cachedEntry != null) {
            _user = cachedEntry.data;
            _isAuthenticated = true;
            debugPrint(
              'Using cached user data from cache service (offline mode)',
            );
          } else {
            final userData = await _storage.getUserData();
            if (userData != null && userData.isNotEmpty) {
              _user = json.decode(userData) as Map<String, dynamic>;
              _isAuthenticated = true;
              debugPrint(
                'Using cached user data from secure storage (offline mode)',
              );
            } else {
              debugPrint(' No cached user data available');
              await _clearAuthData();
            }
          }
        }
      } else {
        // No tokens found
        debugPrint('ℹNo tokens found in storage - user needs to login');
        _isAuthenticated = false;
        _user = null;
      }
    } catch (e) {
      debugPrint('Auth init error: $e');
      await _clearAuthData();
    }

    _isLoading = false;
    notifyListeners();
  }

  // NOTE: Token refresh is now handled automatically by DioClient interceptors
  // No need for manual refresh in AuthProvider anymore

  /// Save tokens to secure storage and memory
  Future<void> _saveTokens(String accessToken, String refreshToken) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;

    await _storage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );

    // Update ApiService with new tokens
    await _apiService.setTokens(accessToken, refreshToken);
  }

  /// Clear all auth data
  Future<void> _clearAuthData() async {
    _isAuthenticated = false;
    _user = null;
    _accessToken = null;
    _refreshToken = null;
    await _storage.clearAll();
    await _apiService.clearTokens();

    // Clear all data caches
    await _cacheService.clearDataCaches();

    // Clear OneSignal registered player ID
    OneSignalService().clearRegisteredPlayerId();
  }

  /// Login with email and password
  Future<Map<String, dynamic>> login(String email, String password) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.login(email, password);

      if (response['success']) {
        final data = response['data'];

        // Extract tokens
        final accessToken = data['accessToken'];
        final refreshToken = data['refreshToken'];
        final user = data['user'];

        if (accessToken != null && refreshToken != null) {
          await _saveTokens(accessToken, refreshToken);
        }

        if (user != null) {
          _user = user;
          debugPrint(' Login: User data received from server: $user');
          debugPrint(' Login: User role from server: ${user['role']}');
          debugPrint(' Login: Normalized role: ${getUserRole()}');
          debugPrint(' Login: isAdmin() check: ${isAdmin()}');
          await _storage.saveUserData(json.encode(_user));
          await _cacheService.cacheUserData(_user!);
        } else {
          debugPrint(' Login: User data is null in response');
        }

        _isAuthenticated = true;
        _errorMessage = null;
        _isLoading = false;
        notifyListeners();

        // Register OneSignal player ID after successful login
        OneSignalService().initializeAndRegister();

        return {'success': true};
      } else {
        _errorMessage = response['message'] ?? 'Login failed';
        _isLoading = false;
        notifyListeners();

        return {'success': false, 'message': _errorMessage};
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';
      _isLoading = false;
      notifyListeners();

      return {'success': false, 'message': _errorMessage};
    }
  }

  /// Register new user
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    String? phone,
    required String password,
  }) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );

      if (response['success']) {
        final data = response['data'];

        // Extract tokens
        final accessToken = data['accessToken'];
        final refreshToken = data['refreshToken'];
        final user = data['user'];

        if (accessToken != null && refreshToken != null) {
          await _saveTokens(accessToken, refreshToken);
        }

        if (user != null) {
          _user = user;
          await _storage.saveUserData(json.encode(_user));
          await _cacheService.cacheUserData(_user!);
        }

        _isAuthenticated = true;
        _errorMessage = null;
        _isLoading = false;
        notifyListeners();

        // Register OneSignal player ID after successful registration
        OneSignalService().initializeAndRegister();

        return {'success': true};
      } else {
        _errorMessage = response['message'] ?? 'Registration failed';
        _isLoading = false;
        notifyListeners();

        return {'success': false, 'message': _errorMessage};
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';
      _isLoading = false;
      notifyListeners();

      return {'success': false, 'message': _errorMessage};
    }
  }

  /// Logout user
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Call logout endpoint
      if (_refreshToken != null) {
        await _apiService.logout();
      }
    } catch (e) {
      debugPrint('Logout error: $e');
    }

    // Clear all auth data regardless of API call result
    await _clearAuthData();

    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Refresh user profile data
  Future<void> refreshProfile() async {
    if (!_isAuthenticated) return;

    try {
      final response = await _apiService.getProfile();

      if (response['success']) {
        _user = response['data'];
        await _storage.saveUserData(json.encode(_user));
        await _cacheService.cacheUserData(_user!);
        notifyListeners();
      } else if (response['needsLogin'] == true ||
          response['statusCode'] == 401) {
        // Session expired
        await logout();
      }
    } catch (e) {
      debugPrint('Profile refresh error: $e');
    }
  }

  /// Update user profile
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.updateProfile(data);

      if (response['success']) {
        _user = response['data'];
        await _storage.saveUserData(json.encode(_user));
        await _cacheService.cacheUserData(_user!);
        notifyListeners();
        return {'success': true};
      } else if (response['needsLogin'] == true ||
          response['statusCode'] == 401) {
        // Session expired
        await logout();
        return {
          'success': false,
          'message': 'Session expired. Please login again.',
          'needsLogin': true,
        };
      } else {
        return {
          'success': false,
          'message': response['message'] ?? 'Update failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Change password
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _apiService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

      if (response['success']) {
        return {'success': true};
      } else if (response['needsLogin'] == true ||
          response['statusCode'] == 401) {
        // Session expired
        await logout();
        return {
          'success': false,
          'message': 'Session expired. Please login again.',
          'needsLogin': true,
        };
      } else {
        return {
          'success': false,
          'message': response['message'] ?? 'Password change failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Get user subscriptions
  /// Note: This endpoint is for regular users only. Admin users should not call this.
  Future<List<dynamic>> getUserSubscriptions() async {
    // Skip for admin users - subscriptions endpoint is for regular users only
    if (isAdmin()) {
      debugPrint('⚠️ getUserSubscriptions: Skipping for admin user');
      return [];
    }

    try {
      debugPrint(' Getting user subscriptions...');

      // Fetch fresh from API using the correct endpoint
      final response = await _apiService.get('/subscriptions/my-favorites');

      debugPrint(' Subscriptions response: success=${response['success']}');

      if (response['success']) {
        final subscriptions = response['data'] as List<dynamic>;
        debugPrint(' Found ${subscriptions.length} subscriptions');
        return subscriptions;
      } else {
        debugPrint(' Failed to get subscriptions: ${response['message']}');
        debugPrint(' Status code: ${response['statusCode']}');

        // If unauthorized, session might be expired
        if (response['statusCode'] == 401 || response['needsLogin'] == true) {
          debugPrint(' Session expired while getting subscriptions');
        }
        
        // If forbidden (403), this endpoint might not be available for this user type
        if (response['statusCode'] == 403) {
          debugPrint('⚠️ Access denied to subscriptions endpoint - this is expected for admin users');
        }
      }

      return [];
    } catch (e) {
      debugPrint(' Error getting subscriptions: $e');
      return [];
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Get user role
  /// Returns 'USER' if role is not found or user is null
  String getUserRole() {
    if (_user == null) {
      debugPrint(' getUserRole: _user is null, returning USER');
      return 'USER';
    }
    final role = _user!['role'] as String?;
    debugPrint(' getUserRole: role from user object = $role');

    // Check if role is null, empty, or whitespace
    if (role == null || role.trim().isEmpty) {
      debugPrint(' getUserRole: role is null/empty, returning USER');
      return 'USER';
    }

    // Normalize role to uppercase and trim whitespace
    final normalizedRole = role.trim().toUpperCase();
    debugPrint(' getUserRole: normalized role = $normalizedRole');

    // Validate that role is one of the expected values
    // If not, default to USER for safety
    const validRoles = ['USER', 'CHURCH_ADMIN', 'SUPER_ADMIN'];
    if (!validRoles.contains(normalizedRole)) {
      debugPrint(
        ' getUserRole: invalid role "$normalizedRole", defaulting to USER',
      );
      return 'USER';
    }

    return normalizedRole;
  }

  /// Check if user is a regular USER (not admin)
  bool isRegularUser() {
    final role = getUserRole();
    final isUser = role == 'USER';
    debugPrint('🔍 isRegularUser: role=$role, isUser=$isUser');
    return isUser;
  }

  /// Check if user is an admin (CHURCH_ADMIN or SUPER_ADMIN)
  /// Returns false for any role that is not explicitly CHURCH_ADMIN or SUPER_ADMIN
  bool isAdmin() {
    if (_user == null) {
      debugPrint('🔍 isAdmin: _user is null, returning false');
      return false;
    }

    final role = getUserRole();

    // Only return true for explicit admin roles
    final isAdminUser = role == 'CHURCH_ADMIN' || role == 'SUPER_ADMIN';

    debugPrint(' isAdmin: role="$role", isAdmin=$isAdminUser');
    debugPrint(' isAdmin: Full user object: $_user');

    // Safety check: explicitly return false for USER role
    if (role == 'USER') {
      debugPrint(' isAdmin: Role is USER, returning false');
      return false;
    }

    return isAdminUser;
  }
}
