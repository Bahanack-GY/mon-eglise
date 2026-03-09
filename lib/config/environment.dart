class Environment {
  // Current environment
  static const String _env = String.fromEnvironment(
    'ENV',
    defaultValue: 'development',
  );

  // Allow override of API URL via environment variable
  // Usage: flutter run --dart-define=API_URL=http://192.168.1.100:3030/api/v1
  static const String _apiUrlOverride = String.fromEnvironment(
    'API_URL',
    defaultValue: '',
  );

  // Default local development URL
  // Uses local network IP for mobile device testing
  // To override, use: flutter run --dart-define=API_URL=http://YOUR_IP:3030/api/v1
  // static const String _localDevUrl = 'https://mychurch.evols.online/api/v1';  
  static const String _localDevUrl = 'http://192.168.1.185:3030/api/v1';

  // API Base URLs for different environments
  static const Map<String, String> _baseUrls = {
    'development': 'https://mychurch.evols.online/api/v1',
    'staging': 'https://staging-api.mychurch.com/api/v1',
    'production': 'https://api.mychurch.com/api/v1',
  };

  // Default fallback URL (in case environment resolution fails)
  static const String _fallbackUrl = 'https://mychurch.evols.online/api/v1';

  // Get current environment
  static String get environment => _env;

  // Get base URL for current environment
  static String get baseUrl {
    // If API_URL is explicitly set via --dart-define, use it
    if (_apiUrlOverride.isNotEmpty) {
      return _apiUrlOverride;
    }

    // In development, prefer local URL for local testing
    if (_env == 'development') {
      return _localDevUrl;
    }

    // Otherwise use the environment-specific URL
    return _baseUrls[_env] ?? _fallbackUrl;
  }

  // Get server URL (without /api/v1 path) for static assets
  static String get serverUrl {
    final url = baseUrl;
    if (url.endsWith('/api/v1')) {
      return url.substring(0, url.length - 7);
    }
    return url;
  }

  // Helper methods to check environment
  static bool get isDevelopment => _env == 'development';
  static bool get isStaging => _env == 'staging';
  static bool get isProduction => _env == 'production';

  // Debug flag
  static bool get enableDebugLogging => isDevelopment || isStaging;
}
