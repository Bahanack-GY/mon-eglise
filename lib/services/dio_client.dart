import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/constants.dart';
import '../config/routes.dart';
import '../main.dart' show navigatorKey;
import 'secure_storage_service.dart';

/// Represents a pending request waiting for token refresh
class _PendingRequest {
  final RequestOptions requestOptions;
  final Completer<Response> completer;

  _PendingRequest({required this.requestOptions, required this.completer});
}

/// Dio HTTP client with automatic token refresh interceptor
class DioClient {
  static final DioClient _instance = DioClient._internal();
  factory DioClient() => _instance;

  late final Dio dio;
  final SecureStorageService _storage = SecureStorageService();
  bool _isRefreshing = false;
  bool _refreshPermanentlyFailed =
      false; // Track if refresh has permanently failed
  final List<_PendingRequest> _pendingRequests = [];

  DioClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Add interceptors
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
        onResponse: _onResponse,
      ),
    );

    // Add logging in debug mode
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (obj) => debugPrint(obj.toString()),
        ),
      );
    }
  }

  /// Decode JWT token to get expiration time
  DateTime? _getTokenExpiration(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        debugPrint('❌ Invalid JWT token format');
        return null;
      }

      // Decode the payload (second part) - JWT uses base64url encoding
      final payload = parts[1];

      // Base64url decoding - add padding if needed
      String normalizedPayload = payload;
      switch (normalizedPayload.length % 4) {
        case 1:
          normalizedPayload += '===';
          break;
        case 2:
          normalizedPayload += '==';
          break;
        case 3:
          normalizedPayload += '=';
          break;
      }

      // Use base64Url.decode which handles URL-safe base64 encoding
      final decoded = utf8.decode(base64Url.decode(normalizedPayload));
      final payloadMap = json.decode(decoded) as Map<String, dynamic>;
      final exp = payloadMap['exp'] as int?;

      if (exp != null) {
        // JWT exp is in seconds since epoch
        return DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      } else {
        debugPrint('⚠️ Token does not contain exp claim');
      }
    } catch (e) {
      debugPrint('❌ Error decoding token: $e');
    }
    return null;
  }

  /// Check if token is about to expire (within 5 minutes)
  bool _isTokenExpiringSoon(String token) {
    final expiration = _getTokenExpiration(token);
    if (expiration == null) return false;

    final now = DateTime.now();
    final timeUntilExpiration = expiration.difference(now);

    // Refresh if token expires within 5 minutes
    return timeUntilExpiration.inMinutes <= 5;
  }

  /// Intercept requests to add authentication token and refresh proactively
  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip adding token for auth endpoints (except refresh which needs it in body)
    if (_isAuthEndpoint(options.path)) {
      debugPrint('🔓 Public endpoint: ${options.path}');
      return handler.next(options);
    }

    // Get access token from secure storage
    var accessToken = await _storage.getAccessToken();

    if (accessToken != null && accessToken.isNotEmpty) {
      // Proactive token refresh - check if token is expiring soon
      if (!_refreshPermanentlyFailed && _isTokenExpiringSoon(accessToken)) {
        debugPrint('⏰ Token expiring soon, refreshing proactively...');

        // Try to refresh token before it expires
        final refreshed = await _refreshToken();

        if (refreshed) {
          // Get the new token
          accessToken = await _storage.getAccessToken();
          debugPrint('✅ Token refreshed proactively');
        } else {
          debugPrint('⚠️ Proactive refresh failed, using existing token');
        }
      }

      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
        // Only show first 20 chars of token for security
        final tokenPreview = accessToken.length > 20
            ? '${accessToken.substring(0, 20)}...'
            : accessToken;
        debugPrint('🔐 Token added to ${options.method} ${options.path}');
        debugPrint('🔐 Token preview: $tokenPreview');
      }
    } else {
      debugPrint(
        '⚠️ No access token available for ${options.method} ${options.path}',
      );
      debugPrint('⚠️ This request will likely fail with 401');
    }

    handler.next(options);
  }

  /// Intercept responses
  void _onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint(
      '✅ Response ${response.statusCode}: ${response.requestOptions.path}',
    );
    handler.next(response);
  }

  /// Intercept errors and handle 401 with automatic token refresh
  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    debugPrint(
      '❌ Error ${err.response?.statusCode}: ${err.requestOptions.path}',
    );

    // Handle 401 Unauthorized - token expired
    if (err.response?.statusCode == 401 &&
        !_isAuthEndpoint(err.requestOptions.path)) {
      // If refresh has permanently failed, don't retry and redirect to login
      if (_refreshPermanentlyFailed) {
        debugPrint('❌ Refresh permanently failed - redirecting to login');
        _redirectToLogin();
        return handler.next(err);
      }

      // Check if this is a refresh token error (revoked/expired)
      final errorMessage =
          err.response?.data?['message']?.toString().toLowerCase() ?? '';
      final isRefreshTokenError =
          errorMessage.contains('refresh token') ||
          errorMessage.contains('revoked') ||
          errorMessage.contains('expired') ||
          errorMessage.contains('invalid');

      // If this is a refresh endpoint error or any endpoint with revoked token message
      if (isRefreshTokenError &&
          err.requestOptions.path.contains('/auth/refresh')) {
        debugPrint('❌ Refresh token is revoked or expired - cannot recover');
        _refreshPermanentlyFailed = true;
        await _storage.clearTokens();
        _redirectToLogin();
        return handler.next(err);
      }

      debugPrint('🔄 Got 401, attempting token refresh...');

      // If already refreshing, queue this request
      if (_isRefreshing) {
        debugPrint('🔄 Token refresh in progress, queueing request...');
        final completer = Completer<Response>();
        _pendingRequests.add(
          _PendingRequest(
            requestOptions: err.requestOptions,
            completer: completer,
          ),
        );

        // Wait for refresh to complete
        try {
          final response = await completer.future;
          return handler.resolve(response);
        } catch (e) {
          return handler.next(err);
        }
      }

      // Try to refresh the token
      final refreshed = await _refreshToken();

      if (refreshed) {
        debugPrint('✅ Token refreshed successfully, retrying original request');

        // Retry the original request with new token
        try {
          final accessToken = await _storage.getAccessToken();
          err.requestOptions.headers['Authorization'] = 'Bearer $accessToken';

          final response = await dio.fetch(err.requestOptions);

          // Process any queued requests
          _processPendingRequests();

          return handler.resolve(response);
        } catch (e) {
          debugPrint('❌ Retry failed: $e');
          _rejectPendingRequests();
          return handler.next(err);
        }
      } else {
        debugPrint('❌ Token refresh failed, user needs to login');
        _rejectPendingRequests();

        // Check if refresh failed due to revoked/expired token
        // This prevents infinite retry loops
        final refreshToken = await _storage.getRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          debugPrint(
            '❌ No refresh token available - marking as permanently failed',
          );
          _refreshPermanentlyFailed = true;
        }

        // Redirect to login page when refresh permanently fails
        _redirectToLogin();

        // Token refresh failed, let the error pass through
        return handler.next(err);
      }
    }

    handler.next(err);
  }

  /// Check if endpoint is an auth endpoint (no token needed)
  bool _isAuthEndpoint(String path) {
    return path.contains('/auth/login') ||
        path.contains('/auth/register') ||
        path.contains('/auth/refresh');
  }

  /// Refresh access token using refresh token
  Future<bool> _refreshToken() async {
    // If refresh has permanently failed, don't attempt
    if (_refreshPermanentlyFailed) {
      debugPrint('❌ Refresh permanently failed - not attempting refresh');
      return false;
    }

    // Prevent multiple simultaneous refresh attempts
    if (_isRefreshing) {
      debugPrint('🔄 Already refreshing, waiting...');
      // Wait for the current refresh to complete
      int attempts = 0;
      while (_isRefreshing && attempts < 50) {
        await Future.delayed(const Duration(milliseconds: 100));
        attempts++;
      }
      // Check if refresh succeeded
      final accessToken = await _storage.getAccessToken();
      return accessToken != null && accessToken.isNotEmpty;
    }

    _isRefreshing = true;

    try {
      final refreshToken = await _storage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        debugPrint('❌ No refresh token available in storage');
        _refreshPermanentlyFailed = true;
        _isRefreshing = false;
        return false;
      }

      debugPrint('🔄 Starting token refresh...');
      debugPrint(
        '🔄 Refresh token (first 20): ${refreshToken.substring(0, refreshToken.length > 20 ? 20 : refreshToken.length)}...',
      );

      // Create a new Dio instance without interceptors to avoid recursion
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: AppConstants.baseUrl,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      final response = await refreshDio
          .post(
            AppConstants.refreshEndpoint,
            data: {'refreshToken': refreshToken},
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw DioException(
                requestOptions: RequestOptions(
                  path: AppConstants.refreshEndpoint,
                ),
                type: DioExceptionType.connectionTimeout,
                message: 'Token refresh timeout',
              );
            },
          );

      debugPrint('🔄 Refresh response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = response.data;
        debugPrint('🔄 Refresh response data: $data');

        final newAccessToken = data['accessToken'];
        final newRefreshToken = data['refreshToken'];

        if (newAccessToken != null && newRefreshToken != null) {
          // Save new tokens
          await _storage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
          );

          // Reset permanent failure flag on successful refresh
          _refreshPermanentlyFailed = false;

          debugPrint(
            '✅ New access token saved (first 20): ${newAccessToken.toString().substring(0, 20)}...',
          );
          debugPrint(
            '✅ New refresh token saved (first 20): ${newRefreshToken.toString().substring(0, 20)}...',
          );
          debugPrint('✅ Token refresh completed successfully');

          _isRefreshing = false;
          return true;
        } else {
          debugPrint(
            '❌ Response missing tokens: accessToken=${newAccessToken != null}, refreshToken=${newRefreshToken != null}',
          );
          // Missing tokens is a permanent failure
          _refreshPermanentlyFailed = true;
        }
      } else {
        debugPrint(
          '❌ Token refresh failed with status: ${response.statusCode}',
        );
        debugPrint('❌ Response body: ${response.data}');

        // Check response body for revoked/expired messages
        final responseData = response.data;
        if (responseData is Map) {
          final errorMessage =
              responseData['message']?.toString().toLowerCase() ?? '';
          if (errorMessage.contains('revoked') ||
              errorMessage.contains('expired') ||
              errorMessage.contains('invalid')) {
            debugPrint(
              '❌ Token refresh failed with permanent error - marking as failed',
            );
            _refreshPermanentlyFailed = true;
            await _storage.clearTokens();
          }
        }
      }

      _isRefreshing = false;
      return false;
    } on DioException catch (e) {
      debugPrint('❌ Token refresh DioException: ${e.type}');
      debugPrint('❌ DioException message: ${e.message}');
      debugPrint('❌ Response status: ${e.response?.statusCode}');
      debugPrint('❌ Response data: ${e.response?.data}');

      // Check if refresh token is revoked or expired
      final errorMessage =
          e.response?.data?['message']?.toString().toLowerCase() ?? '';
      final isPermanentFailure =
          errorMessage.contains('revoked') ||
          errorMessage.contains('expired') ||
          errorMessage.contains('invalid') ||
          e.response?.statusCode == 401;

      if (isPermanentFailure) {
        debugPrint(
          '❌ Refresh token is revoked/expired/invalid - marking as permanently failed',
        );
        _refreshPermanentlyFailed = true;
        await _storage.clearTokens();
      }

      _isRefreshing = false;
      return false;
    } catch (e) {
      debugPrint('❌ Token refresh exception: $e');
      _isRefreshing = false;
      return false;
    }
  }

  /// Process pending requests after successful token refresh
  void _processPendingRequests() {
    if (_pendingRequests.isEmpty) return;

    debugPrint('🔄 Processing ${_pendingRequests.length} pending requests...');

    final pending = List<_PendingRequest>.from(_pendingRequests);
    _pendingRequests.clear();

    for (final pendingRequest in pending) {
      _storage.getAccessToken().then((accessToken) async {
        if (accessToken != null && accessToken.isNotEmpty) {
          try {
            pendingRequest.requestOptions.headers['Authorization'] =
                'Bearer $accessToken';
            final response = await dio.fetch(pendingRequest.requestOptions);
            pendingRequest.completer.complete(response);
          } catch (e) {
            pendingRequest.completer.completeError(e);
          }
        } else {
          pendingRequest.completer.completeError('No access token available');
        }
      });
    }
  }

  /// Reject all pending requests
  void _rejectPendingRequests() {
    if (_pendingRequests.isEmpty) return;

    debugPrint('❌ Rejecting ${_pendingRequests.length} pending requests...');

    final pending = List<_PendingRequest>.from(_pendingRequests);
    _pendingRequests.clear();

    for (final pendingRequest in pending) {
      pendingRequest.completer.completeError('Token refresh failed');
    }
  }

  /// Make GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.get(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Make POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Make PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.put(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Make PATCH request
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.patch(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Make DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.delete(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Reset permanent failure flag (called after successful login)
  void resetRefreshFailure() {
    _refreshPermanentlyFailed = false;
    debugPrint('✅ Refresh failure flag reset');
  }

  /// Check if refresh has permanently failed
  bool get hasRefreshPermanentlyFailed => _refreshPermanentlyFailed;

  /// Redirect to login page when session expires
  void _redirectToLogin() {
    // Use the global navigator key to redirect to login
    final navigator = navigatorKey.currentState;
    if (navigator != null && navigator.mounted) {
      debugPrint('🔄 Redirecting to login page...');
      // Clear the navigation stack and push login page
      navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    } else {
      debugPrint('⚠️ Navigator not available for redirect');
    }
  }
}
