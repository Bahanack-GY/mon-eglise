import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'api_service.dart';

/// Service to handle OneSignal player ID registration
class OneSignalService {
  static final OneSignalService _instance = OneSignalService._internal();
  factory OneSignalService() => _instance;
  OneSignalService._internal();

  final ApiService _apiService = ApiService();
  String? _lastRegisteredPlayerId;

  /// Register OneSignal player ID with the backend
  /// This should be called after login/registration and on app startup
  Future<void> registerPlayerId() async {
    try {
      // Get the current player ID from OneSignal
      // In OneSignal Flutter SDK v5, use pushSubscription.id (async)
      String? playerId;

      try {
        playerId = OneSignal.User.pushSubscription.id;
        if (playerId != null && playerId.isNotEmpty) {
          debugPrint('📱 [OneSignal] Got player ID: $playerId');
        }
      } catch (e) {
        debugPrint('⚠️ [OneSignal] Error getting pushSubscription.id: $e');
      }

      if (playerId == null || playerId.isEmpty) {
        debugPrint(
          '⚠️ [OneSignal] No player ID available yet. OneSignal may still be initializing.',
        );
        try {
          final subscriptionId = OneSignal.User.pushSubscription.id;
          debugPrint(
            '⚠️ [OneSignal] Current pushSubscription.id: $subscriptionId',
          );
        } catch (e) {
          debugPrint('⚠️ [OneSignal] Could not get subscription ID: $e');
        }
        return;
      }

      // Skip if we already registered this player ID
      if (_lastRegisteredPlayerId == playerId) {
        debugPrint('ℹ️ [OneSignal] Player ID already registered: $playerId');
        return;
      }

      debugPrint('📱 [OneSignal] Registering player ID: $playerId');

      // Get current user name from cached data (more efficient than API call)
      String? userName;
      final userData = await _apiService.getSavedUserData();
      if (userData != null) {
        userName = userData['name'] as String?;
      }

      // If not in cache, try to get from API
      if (userName == null || userName.isEmpty) {
        debugPrint(
          '⚠️ [OneSignal] User name not in cache, fetching from API...',
        );
        final profileResponse = await _apiService.get('/users/profile/me');
        if (profileResponse['success'] && profileResponse['data'] != null) {
          userName = profileResponse['data']['name'] as String?;
        }
      }

      if (userName == null || userName.isEmpty) {
        debugPrint(
          '❌ [OneSignal] Cannot register player ID: user name is required but not available',
        );
        return;
      }

      // Update user profile with the player ID
      // Include name as it's required by the backend DTO validation
      final response = await _apiService.patch(
        '/users/profile/me',
        body: {'name': userName, 'onesignalPlayerId': playerId},
      );

      if (response['success']) {
        _lastRegisteredPlayerId = playerId;
        debugPrint(
          '✅ [OneSignal] Player ID registered successfully: $playerId',
        );
      } else {
        debugPrint(
          '❌ [OneSignal] Failed to register player ID: ${response['message'] ?? 'Unknown error'}',
        );
      }
    } catch (e) {
      debugPrint('❌ [OneSignal] Error registering player ID: $e');
      // Don't throw - we don't want this to break the app
    }
  }

  /// Initialize OneSignal and register player ID
  /// Call this after user is authenticated
  Future<void> initializeAndRegister() async {
    try {
      debugPrint('🚀 [OneSignal] Starting player ID registration...');

      // Wait a bit for OneSignal to initialize
      await Future.delayed(const Duration(seconds: 1));

      // Listen for subscription changes
      OneSignal.User.pushSubscription.addObserver((state) {
        final newId = state.current.id;
        if (newId != null &&
            newId.isNotEmpty &&
            newId != _lastRegisteredPlayerId) {
          debugPrint(
            '📱 [OneSignal] Subscription changed, registering new player ID: $newId',
          );
          registerPlayerId();
        }
      });

      // Register initial player ID (with retry logic)
      int retries = 5;
      while (retries > 0) {
        await registerPlayerId();
        if (_lastRegisteredPlayerId != null) {
          debugPrint(
            '✅ [OneSignal] Successfully registered player ID after ${5 - retries + 1} attempt(s)',
          );
          break; // Successfully registered
        }
        retries--;
        if (retries > 0) {
          debugPrint(
            '⏳ [OneSignal] Retrying player ID registration in 2 seconds... ($retries attempts left)',
          );
          await Future.delayed(const Duration(seconds: 2));
        } else {
          debugPrint(
            '❌ [OneSignal] Failed to register player ID after all retries',
          );
        }
      }
    } catch (e) {
      debugPrint('❌ [OneSignal] Error initializing: $e');
    }
  }

  /// Clear registered player ID (call on logout)
  void clearRegisteredPlayerId() {
    _lastRegisteredPlayerId = null;
  }
}
