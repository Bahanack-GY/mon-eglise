import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/constants.dart';
import 'dio_client.dart';
import 'secure_storage_service.dart';

/// API Service using Dio with automatic token refresh
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  final DioClient _dioClient = DioClient();
  final SecureStorageService _storage = SecureStorageService();

  ApiService._internal() {
    if (kDebugMode) {
      debugPrint(' API Service initialized with Dio');
    }
  }

  /// Initialize - load tokens into DioClient
  Future<void> init() async {
    // Tokens are loaded automatically by DioClient interceptors
    debugPrint('🚀 API Service init called');
  }

  /// Set tokens (used by AuthProvider)
  Future<void> setTokens(String accessToken, String refreshToken) async {
    await _storage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    // Reset refresh failure flag when new tokens are set
    _dioClient.resetRefreshFailure();
  }

  /// Clear tokens
  Future<void> clearTokens() async {
    await _storage.clearTokens();
  }

  /// Save user data
  Future<void> _saveUserData(Map<String, dynamic> userData) async {
    await _storage.saveUserData(json.encode(userData));
  }

  /// Get saved user data
  Future<Map<String, dynamic>?> getSavedUserData() async {
    final userDataString = await _storage.getUserData();
    if (userDataString != null && userDataString.isNotEmpty) {
      return json.decode(userDataString) as Map<String, dynamic>;
    }
    return null;
  }

  /// Clear all auth data
  Future<void> clearToken() async {
    await _storage.clearAll();
  }

  /// Public method to refresh token (used by AuthProvider)
  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    try {
      final response = await _dioClient.post(
        AppConstants.refreshEndpoint,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      } else {
        return {
          'success': false,
          'message': response.data?['message'] ?? 'Token refresh failed',
          'statusCode': response.statusCode,
        };
      }
    } on DioException catch (e) {
      return {
        'success': false,
        'message':
            e.response?.data?['message'] ?? 'Network error: ${e.message}',
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Convert Dio response to standard format
  Map<String, dynamic> _handleResponse(Response response) {
    final statusCode = response.statusCode ?? 0;

    if (statusCode >= 200 && statusCode < 300) {
      return {'success': true, 'data': response.data, 'statusCode': statusCode};
    } else {
      dynamic message =
          response.data?['message'] ??
          response.data?['error'] ??
          'Request failed';
      if (message is List) {
        message = message.join(', ');
      }
      return {
        'success': false,
        'message': message,
        'statusCode': statusCode,
        'data': response.data,
      };
    }
  }

  /// Convert Dio error to standard format
  Map<String, dynamic> _handleError(DioException error) {
    if (kDebugMode) {
      debugPrint('❌ API Error: ${error.type} - ${error.message}');
      debugPrint('❌ Response: ${error.response?.data}');
    }

    // Handle timeout errors specifically
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return {
        'success': false,
        'message':
            'Request timeout. The server is taking too long to respond. Please try again.',
        'statusCode': 408,
        'timeout': true,
      };
    }

    final statusCode = error.response?.statusCode ?? 0;

    // Check if unauthorized
    if (statusCode == 401) {
      // Check if refresh has permanently failed
      final dioClient = DioClient();
      final refreshPermanentlyFailed = dioClient.hasRefreshPermanentlyFailed;

      final errorMessage =
          error.response?.data?['message'] ?? 'Unauthorized. Please login.';

      return {
        'success': false,
        'message': refreshPermanentlyFailed
            ? 'Session expired. Please login again.'
            : errorMessage,
        'statusCode': 401,
        'needsLogin': true,
        'refreshPermanentlyFailed': refreshPermanentlyFailed,
      };
    }

    // Check if forbidden (403) - access denied
    if (statusCode == 403) {
      final errorMessage = error.response?.data?['message'] as String?;

      // Provide user-friendly message for 403 errors
      final message = errorMessage?.isNotEmpty == true
          ? errorMessage
          : 'Access denied. You do not have permission to perform this action.';

      if (kDebugMode) {
        debugPrint('❌ 403 Forbidden: $message');
        debugPrint('❌ Endpoint: ${error.requestOptions.path}');
      }

      return {
        'success': false,
        'message': message,
        'statusCode': 403,
        'data': error.response?.data,
        'accessDenied': true,
      };
    }

    // Handle other errors
    dynamic message =
        error.response?.data?['message'] ?? error.message ?? 'Request failed';
    if (message is List) {
      message = message.join(', ');
    }

    return {
      'success': false,
      'message': message,
      'statusCode': statusCode,
      'data': error.response?.data,
    };
  }

  /// POST request
  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
  }) async {
    try {
      final response = await _dioClient.post(endpoint, data: body);
      return _handleResponse(response);
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// GET request
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool includeAuth = true,
  }) async {
    try {
      final response = await _dioClient.get(
        endpoint,
        queryParameters: queryParams,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// PUT request
  Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
  }) async {
    try {
      final response = await _dioClient.put(endpoint, data: body);
      return _handleResponse(response);
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// PATCH request
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
  }) async {
    try {
      final response = await _dioClient.patch(endpoint, data: body);
      return _handleResponse(response);
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// DELETE request
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    bool includeAuth = true,
  }) async {
    try {
      final response = await _dioClient.delete(endpoint);
      return _handleResponse(response);
    } on DioException catch (e) {
      return _handleError(e);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // ============ Authentication APIs ============

  /// Login
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await post(
      AppConstants.loginEndpoint,
      body: {'email': email, 'password': password},
      includeAuth: false,
    );

    if (response['success']) {
      final data = response['data'];
      if (data['accessToken'] != null && data['refreshToken'] != null) {
        await setTokens(data['accessToken'], data['refreshToken']);
      }
      if (data['user'] != null) {
        await _saveUserData(data['user']);
      }
    }

    return response;
  }

  /// Register
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    String? phone,
    required String password,
  }) async {
    final body = {'name': name, 'email': email, 'password': password};

    if (phone != null && phone.isNotEmpty) {
      body['phone'] = phone;
    }

    final response = await post(
      AppConstants.registerEndpoint,
      body: body,
      includeAuth: false,
    );

    if (response['success']) {
      final data = response['data'];
      if (data['accessToken'] != null && data['refreshToken'] != null) {
        await setTokens(data['accessToken'], data['refreshToken']);
      }
      if (data['user'] != null) {
        await _saveUserData(data['user']);
      }
    }

    return response;
  }

  /// Logout
  Future<Map<String, dynamic>> logout() async {
    final refreshToken = await _storage.getRefreshToken();
    final response = await post(
      AppConstants.logoutEndpoint,
      body: {'refreshToken': refreshToken},
    );
    await clearToken();
    return response;
  }

  /// Check if user is authenticated
  bool get isAuthenticated {
    // This will be checked by AuthProvider
    return true;
  }

  // ============ User APIs ============

  /// Get user profile
  Future<Map<String, dynamic>> getProfile() async {
    return await get(AppConstants.profileEndpoint);
  }

  /// Update user profile
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    return await patch(AppConstants.profileEndpoint, body: data);
  }

  /// Change password
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return await post(
      AppConstants.changePasswordEndpoint,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  // ============ Churches APIs ============

  /// Get all churches
  Future<Map<String, dynamic>> getChurches({
    Map<String, String>? filters,
  }) async {
    return await get(AppConstants.churchesEndpoint, queryParams: filters);
  }

  /// Get single church
  Future<Map<String, dynamic>> getChurch(String churchId) async {
    return await get('${AppConstants.churchesEndpoint}/$churchId');
  }

  /// Subscribe to church
  Future<Map<String, dynamic>> subscribeToChurch(
    String churchId, {
    bool notificationsEnabled = true,
  }) async {
    return await post(
      '/subscriptions',
      body: {
        'churchId': churchId,
        'notificationsEnabled': notificationsEnabled,
      },
    );
  }

  /// Follow church
  Future<Map<String, dynamic>> followChurch(String churchId) async {
    return await post('${AppConstants.churchesEndpoint}/$churchId/follow');
  }

  /// Unfollow church
  Future<Map<String, dynamic>> unfollowChurch(String churchId) async {
    return await delete('${AppConstants.churchesEndpoint}/$churchId/follow');
  }

  // ============ Quests APIs ============

  /// Get all quests
  Future<Map<String, dynamic>> getQuests({Map<String, String>? filters}) async {
    return await get(AppConstants.questsEndpoint, queryParams: filters);
  }

  /// Get single quest
  Future<Map<String, dynamic>> getQuest(String questId) async {
    return await get('${AppConstants.questsEndpoint}/$questId');
  }

  /// Contribute to quest
  Future<Map<String, dynamic>> contributeToQuest(
    String questId,
    double amount,
  ) async {
    return await post(
      '${AppConstants.questsEndpoint}/$questId/contribute',
      body: {'amount': amount},
    );
  }

  // ============ Announcements APIs ============

  /// Get all announcements
  Future<Map<String, dynamic>> getAnnouncements({
    Map<String, String>? filters,
  }) async {
    return await get(AppConstants.announcementsEndpoint, queryParams: filters);
  }

  /// Get single announcement
  Future<Map<String, dynamic>> getAnnouncement(String announcementId) async {
    return await get('${AppConstants.announcementsEndpoint}/$announcementId');
  }

  // ============ Contributions APIs ============

  /// Get user contributions
  Future<Map<String, dynamic>> getContributions({
    Map<String, String>? filters,
  }) async {
    return await get(AppConstants.contributionsEndpoint, queryParams: filters);
  }

  // ============ Activities APIs ============

  /// Get all activities for user's subscribed churches
  Future<Map<String, dynamic>> getActivities({
    Map<String, String>? filters,
  }) async {
    // Try to get activities from user endpoint
    // This endpoint should return activities for user's subscribed churches
    final response = await get(
      '/activities/user/my-activities',
      queryParams: filters,
    );

    // If endpoint exists and returns data, use it
    if (response['success'] && response['data'] != null) {
      return response;
    }

    // Fallback: Get activities from notifications (activities are sent as notifications)
    // For now, return empty list if endpoint doesn't exist
    // The backend should implement a user-facing activities endpoint
    if (kDebugMode) {
      debugPrint(
        '⚠️ Activities endpoint not available. Activities may be available through notifications.',
      );
    }

    return {'success': true, 'data': []};
  }

  /// Get single activity
  Future<Map<String, dynamic>> getActivity(String activityId) async {
    return await get('${AppConstants.activitiesEndpoint}/$activityId');
  }

  // ============ Notifications APIs ============

  /// Get all notifications for the current user
  Future<Map<String, dynamic>> getNotifications() async {
    return await get(AppConstants.notificationsEndpoint);
  }

  /// Get unread notifications count
  Future<Map<String, dynamic>> getUnreadNotificationsCount() async {
    return await get('${AppConstants.notificationsEndpoint}/unread-count');
  }

  /// Mark a notification as read
  Future<Map<String, dynamic>> markNotificationAsRead(
    String notificationId,
  ) async {
    return await patch(
      '${AppConstants.notificationsEndpoint}/$notificationId/read',
    );
  }

  /// Mark all notifications as read
  Future<Map<String, dynamic>> markAllNotificationsAsRead() async {
    return await patch('${AppConstants.notificationsEndpoint}/mark-all-read');
  }

  /// Delete a notification
  Future<Map<String, dynamic>> deleteNotification(String notificationId) async {
    return await delete(
      '${AppConstants.notificationsEndpoint}/$notificationId',
    );
  }

  /// Get single contribution
  Future<Map<String, dynamic>> getContribution(String contributionId) async {
    return await get('${AppConstants.contributionsEndpoint}/$contributionId');
  }

  // ============ Donations APIs ============

  /// Make a donation
  Future<Map<String, dynamic>> makeDonation({
    required String campaignId,
    required double amount,
    String? message,
    bool isAnonymous = false,
    required String paymentProvider,
    required String paymentPhone,
  }) async {
    final body = {
      'campaignId': campaignId,
      'amount': amount,
      'message': message,
      'isAnonymous': isAnonymous,
      'paymentProvider': paymentProvider,
      'paymentPhone': paymentPhone,
    };

    if (kDebugMode) {
      debugPrint('📤 Making donation request: $body');
    }

    final response = await post('/donations', body: body);

    if (kDebugMode) {
      debugPrint('📥 Donation Response: $response');
    }

    return response;
  }

  // ============ Payment Status APIs ============

  /// Get payment/transaction status by transaction ID
  Future<Map<String, dynamic>> getPaymentStatus(String transactionId) async {
    if (kDebugMode) {
      debugPrint('📤 Checking payment status for transaction: $transactionId');
    }

    try {
      // Use longer timeout for payment status checks (60 seconds)
      final response = await _dioClient.dio.get(
        '/payments/transaction/$transactionId',
        options: Options(
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
        ),
      );

      final result = _handleResponse(response);

      if (kDebugMode) {
        debugPrint('📥 Payment Status Response: $result');
      }

      return result;
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Payment status request failed: ${e.type}');
        debugPrint('   Message: ${e.message}');
      }
      return _handleError(e);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Payment status error: $e');
      }
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Poll payment status until completion or timeout
  /// Returns final status when payment completes (success/failed) or times out
  Future<Map<String, dynamic>> pollPaymentStatus({
    required String transactionId,
    int maxAttempts = 40, // 40 attempts * 3 seconds = 2 minutes
    Duration interval = const Duration(seconds: 3),
  }) async {
    int attempts = 0;

    while (attempts < maxAttempts) {
      attempts++;

      if (kDebugMode) {
        debugPrint(
          '🔄 Polling payment status (attempt $attempts/$maxAttempts)',
        );
      }

      try {
        final response = await getPaymentStatus(transactionId);

        if (!response['success']) {
          // If it's a timeout, log it but continue polling
          if (response['timeout'] == true) {
            if (kDebugMode) {
              debugPrint(
                '⚠️ Request timeout on attempt $attempts, continuing to poll...',
              );
            }
          }
          // If API call fails, continue polling
          await Future.delayed(interval);
          continue;
        }

        final data = response['data'];

        // Safely extract status with null check
        if (data == null) {
          if (kDebugMode) {
            debugPrint('⚠️ Payment status response data is null');
          }
          await Future.delayed(interval);
          continue;
        }

        final status = data['status'] as String?;

        if (status == null) {
          if (kDebugMode) {
            debugPrint('⚠️ Payment status field is null in response');
          }
          await Future.delayed(interval);
          continue;
        }

        if (kDebugMode) {
          debugPrint('💳 Payment status: $status');
        }

        // If payment is completed or failed, return
        if (status == 'completed' || status == 'failed') {
          return response;
        }

        // If still pending, wait and continue
        if (attempts < maxAttempts) {
          await Future.delayed(interval);
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('❌ Error polling payment status: $e');
        }
        // Continue polling even if there's an error
        if (attempts < maxAttempts) {
          await Future.delayed(interval);
        }
      }
    }

    // Timeout - payment still pending
    return {
      'success': false,
      'message':
          'Payment verification timeout. Your payment is still being processed.',
      'timeout': true,
    };
  }
}
