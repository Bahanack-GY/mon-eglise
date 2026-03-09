import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

/// Utility class for handling errors in a user-friendly way
/// Never exposes technical details, exceptions, or stack traces to users
class ErrorHandler {
  /// Maximum number of retry attempts
  static const int maxRetries = 3;

  /// Show a generic error message to the user
  /// Never shows technical details, exceptions, or stack traces
  static void showError(
    BuildContext context, {
    String? customMessage,
    String errorKey = 'error_try_again',
  }) {
    // Prevent using context if it's no longer mounted
    if (!context.mounted) return;

    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final message = customMessage ?? languageProvider.translate(errorKey);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: languageProvider.translate('cancel'),
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  /// Show error for loading data
  static void showLoadingError(BuildContext context) {
    showError(context, errorKey: 'error_loading_data');
  }

  /// Show error for saving data
  static void showSavingError(BuildContext context) {
    showError(context, errorKey: 'error_saving_data');
  }

  /// Show network error
  static void showNetworkError(BuildContext context) {
    showError(context, errorKey: 'error_network');
  }

  /// Show invalid credentials error (for login)
  static void showInvalidCredentialsError(
    BuildContext context, {
    bool isLogin = false,
  }) {
    final errorKey = isLogin
        ? 'invalid_credentials_login'
        : 'invalid_credentials';
    showError(context, errorKey: errorKey);
  }

  /// Show specific error message from API response
  /// Handles common error cases with user-friendly messages
  static void showApiError(
    BuildContext context,
    Map<String, dynamic>? response, {
    String? defaultMessage,
  }) {
    if (response == null) {
      showNetworkError(context);
      return;
    }

    final message = response['message'] as String?;
    final statusCode = response['statusCode'] as int?;

    // Handle specific error cases
    if (statusCode == 401) {
      // Check if it's login (invalid credentials) or expired token
      final errorMessage = (message ?? '').toLowerCase();
      if (errorMessage.contains('credential') ||
          errorMessage.contains('password') ||
          (errorMessage.contains('email') &&
              !errorMessage.contains('exist') &&
              !errorMessage.contains('taken')) || // Exclude registration errors
          errorMessage.contains('invalid') ||
          errorMessage.contains('incorrect')) {
        // Check if this is from login page by checking the route
        final isLogin =
            ModalRoute.of(context)?.settings.name?.contains('login') ?? false;
        showInvalidCredentialsError(context, isLogin: isLogin);
      } else {
        showError(context, errorKey: 'session_expired');
      }
      return;
    }

    // Check for registration errors (409 Conflict or 400 Bad Request usually)
    if (statusCode == 409 || statusCode == 400) {
      final errorMessage = (message ?? '').toLowerCase();
      if (errorMessage.contains('email') &&
          (errorMessage.contains('exist') || errorMessage.contains('taken'))) {
        showError(context, errorKey: 'email_exists');
        return;
      }
    }

    if (statusCode == 404) {
      showError(context, errorKey: 'not_found');
      return;
    }

    if (statusCode == 403) {
      // Check if there's a custom message from the API
      final customMessage = response['message'] as String?;
      if (customMessage != null && customMessage.isNotEmpty) {
        // Use the API's message if it's user-friendly
        showError(context, customMessage: customMessage);
      } else {
        // Otherwise use the translated error key
        showError(context, errorKey: 'access_denied');
      }
      return;
    }

    if (statusCode == 500 || statusCode == 502 || statusCode == 503) {
      showError(context, errorKey: 'server_error');
      return;
    }

    // Show custom message if provided and valid
    // Note: Server messages might be in English, so we prefer translated messages
    // Only show server message if it's a simple, user-friendly message
    if (message != null && message.isNotEmpty) {
      // Clean up technical error messages
      final cleanMessage = _cleanErrorMessage(message);

      // If the message looks like a technical error, use default translated message instead
      final isTechnical =
          cleanMessage.toLowerCase().contains('error') ||
          cleanMessage.toLowerCase().contains('exception') ||
          cleanMessage.toLowerCase().contains('failed') ||
          cleanMessage.length > 100; // Long messages are likely technical

      if (isTechnical && defaultMessage != null) {
        showError(context, customMessage: defaultMessage);
      } else {
        // Show cleaned server message (might not be translated, but user-friendly)
        showError(context, customMessage: cleanMessage);
      }
    } else if (defaultMessage != null) {
      showError(context, customMessage: defaultMessage);
    } else {
      showError(context);
    }
  }

  /// Clean error message to make it user-friendly
  /// Removes technical details, stack traces, etc.
  static String _cleanErrorMessage(String message) {
    // Remove common technical prefixes
    String cleaned = message;

    // Remove stack trace indicators
    cleaned = cleaned.split('\n').first;
    cleaned = cleaned.split('at ').first;

    // Remove common technical error prefixes
    final technicalPrefixes = [
      'Error: ',
      'Exception: ',
      'TypeError: ',
      'ReferenceError: ',
    ];

    for (final prefix in technicalPrefixes) {
      if (cleaned.startsWith(prefix)) {
        cleaned = cleaned.substring(prefix.length);
      }
    }

    // Capitalize first letter
    if (cleaned.isNotEmpty) {
      cleaned = cleaned[0].toUpperCase() + cleaned.substring(1);
    }

    return cleaned.trim();
  }

  /// Show retry message to user
  static void showRetryMessage(BuildContext context, int attemptNumber) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final message =
        '${languageProvider.translate('retrying')}... '
        '${languageProvider.translate('retry_attempt')} $attemptNumber ${languageProvider.translate('of')} $maxRetries';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFF125777),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Execute an async operation with automatic retry logic
  /// Retries up to 3 times on failure
  /// Shows user-friendly messages during retries
  /// Never exposes technical details to the user
  ///
  /// [operation] - The async operation to execute
  /// [context] - BuildContext for showing messages (optional, if null, no messages shown)
  /// [onError] - Optional callback when all retries fail
  /// [errorKey] - Translation key for error message
  ///
  /// Returns the result of the operation, or null if all retries failed
  static Future<T?> executeWithRetry<T>({
    required Future<T> Function() operation,
    BuildContext? context,
    VoidCallback? onError,
    String errorKey = 'error_try_again',
  }) async {
    int attempts = 0;

    while (attempts < maxRetries) {
      try {
        attempts++;

        // Show retry message if not the first attempt
        if (attempts > 1 && context != null && context.mounted) {
          showRetryMessage(context, attempts);
          // Small delay to show the retry message
          await Future.delayed(const Duration(milliseconds: 500));
        }

        // Execute the operation
        final result = await operation();
        return result;
      } catch (e) {
        // Log error for debugging (never shown to user)
        debugPrint('Error on attempt $attempts/$maxRetries: $e');

        // If this was the last attempt, show error and call onError callback
        if (attempts >= maxRetries) {
          if (context != null && context.mounted) {
            showError(context, errorKey: errorKey);
          }
          onError?.call();
          return null;
        }

        // Wait before retrying (exponential backoff)
        await Future.delayed(Duration(milliseconds: 500 * attempts));
      }
    }

    return null;
  }

  /// Execute an async operation with retry for API calls
  /// Specifically designed for API responses with success/data structure
  /// Automatically determines error type (network, loading, etc.)
  ///
  /// [operation] - The async operation that returns a Map response
  /// [context] - BuildContext for showing messages (optional)
  /// [onError] - Optional callback when all retries fail
  /// [errorKey] - Translation key for error message
  ///
  /// Returns the result Map, or null if all retries failed
  static Future<Map<String, dynamic>?> executeApiWithRetry({
    required Future<Map<String, dynamic>> Function() operation,
    BuildContext? context,
    VoidCallback? onError,
    String errorKey = 'error_loading_data',
  }) async {
    return await executeWithRetry<Map<String, dynamic>>(
      operation: operation,
      context: context,
      onError: onError,
      errorKey: errorKey,
    );
  }

  /// Handle API response errors
  /// Returns true if there was an error, false otherwise
  static bool handleApiResponse(
    BuildContext context,
    Map<String, dynamic>? response,
  ) {
    if (response == null || !response['success']) {
      showError(context);
      return true;
    }
    return false;
  }

  /// Safely handle errors without exposing details
  /// Use this in catch blocks to ensure no technical info leaks to users
  ///
  /// Example:
  /// ```dart
  /// try {
  ///   await someOperation();
  /// } catch (e, stackTrace) {
  ///   ErrorHandler.handleException(context, e, stackTrace);
  /// }
  /// ```
  static void handleException(
    BuildContext context,
    Object error,
    StackTrace? stackTrace, {
    String errorKey = 'error_try_again',
  }) {
    // Log for debugging (never shown to user)
    debugPrint('Exception occurred: $error');
    if (stackTrace != null) {
      debugPrint('Stack trace: $stackTrace');
    }

    // Show user-friendly message (no technical details)
    if (context.mounted) {
      showError(context, errorKey: errorKey);
    }
  }
}
