import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';

/// Provider for managing announcements with caching
class AnnouncementProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  List<Map<String, dynamic>> _announcements = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastFetchTime;

  List<Map<String, dynamic>> get announcements => _announcements;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastFetchTime => _lastFetchTime;

  /// Initialize provider with cached data
  Future<void> init() async {
    // Load from cache first
    final cachedEntry = _cacheService.getCachedAnnouncements();

    if (cachedEntry != null) {
      _announcements = List<Map<String, dynamic>>.from(
        cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
      );
      _lastFetchTime = cachedEntry.timestamp;

      if (kDebugMode) {
        debugPrint('📢 Loaded ${_announcements.length} announcements from cache');
      }

      // If cache is still valid, we're done
      if (!cachedEntry.isExpired) {
        notifyListeners();
        return;
      }

      // Cache expired, notify listeners with stale data first
      notifyListeners();
    }

    // Fetch fresh data in background
    await fetchAnnouncements(forceRefresh: false);
  }

  /// Fetch announcements from API with cache support
  Future<void> fetchAnnouncements({
    bool forceRefresh = false,
    Map<String, String>? filters,
  }) async {
    // Check cache first if not forcing refresh
    if (!forceRefresh) {
      final cachedEntry = _cacheService.getCachedAnnouncements();

      if (cachedEntry != null && !cachedEntry.isExpired) {
        _announcements = List<Map<String, dynamic>>.from(
          cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
        );
        _lastFetchTime = cachedEntry.timestamp;

        if (kDebugMode) {
          debugPrint('📢 Using cached announcements (${cachedEntry.remainingSeconds}s remaining)');
        }

        notifyListeners();
        return;
      }
    }

    // Fetch from API
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        debugPrint('📢 Fetching announcements from API...');
      }

      final response = await _apiService.getAnnouncements(filters: filters);

      if (response['success']) {
        _announcements = List<Map<String, dynamic>>.from(
          response['data']?.map((item) => Map<String, dynamic>.from(item)) ?? [],
        );
        _lastFetchTime = DateTime.now();
        _errorMessage = null;

        // Cache the data
        await _cacheService.cacheAnnouncements(_announcements);

        if (kDebugMode) {
          debugPrint('✅ Fetched and cached ${_announcements.length} announcements');
        }
      } else {
        _errorMessage = response['message'] ?? 'Failed to fetch announcements';

        if (kDebugMode) {
          debugPrint('❌ Failed to fetch announcements: $_errorMessage');
        }

        // If we have cached data (even expired), use it as fallback
        final cachedEntry = _cacheService.getCachedAnnouncements();
        if (cachedEntry != null && _announcements.isEmpty) {
          _announcements = List<Map<String, dynamic>>.from(
            cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
          );
          _lastFetchTime = cachedEntry.timestamp;

          if (kDebugMode) {
            debugPrint('📢 Using stale cache as fallback');
          }
        }
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';

      if (kDebugMode) {
        debugPrint('❌ Error fetching announcements: $e');
      }

      // Use cached data as fallback
      final cachedEntry = _cacheService.getCachedAnnouncements();
      if (cachedEntry != null && _announcements.isEmpty) {
        _announcements = List<Map<String, dynamic>>.from(
          cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
        );
        _lastFetchTime = cachedEntry.timestamp;

        if (kDebugMode) {
          debugPrint('📢 Using cached data due to network error');
        }
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Refresh announcements (force fetch from API)
  Future<void> refresh() async {
    await fetchAnnouncements(forceRefresh: true);
  }

  /// Clear announcements and cache
  Future<void> clearAnnouncements() async {
    _announcements = [];
    _lastFetchTime = null;
    _errorMessage = null;
    await _cacheService.deleteCache(CacheConfig.announcementsKey);
    notifyListeners();

    if (kDebugMode) {
      debugPrint('📢 Announcements cleared');
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
