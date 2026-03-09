import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';
import '../services/reminder_service.dart';
import '../models/activity.dart';

/// Provider for managing activities with caching
class ActivityProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();
  final ReminderService _reminderService = ReminderService();

  List<Activity> _activities = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastFetchTime;

  List<Activity> get activities => _activities;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastFetchTime => _lastFetchTime;

  /// Get activities filtered by type
  List<Activity> getActivitiesByType(ActivityType type) {
    return _activities.where((a) => a.type == type).toList();
  }

  /// Get upcoming activities (scheduled for future)
  List<Activity> get upcomingActivities {
    return _activities.where((a) => a.isUpcoming).toList()
      ..sort((a, b) => (a.scheduledAt ?? DateTime.now())
          .compareTo(b.scheduledAt ?? DateTime.now()));
  }

  /// Get active prayer recalls
  List<Activity> get activePrayerRecalls {
    return _activities
        .where((a) => a.type == ActivityType.prayerRecall && a.isActive)
        .toList();
  }

  /// Initialize provider with cached data
  Future<void> init() async {
    // Load from cache first
    final cachedEntry = _cacheService.getCachedActivities();

    if (cachedEntry != null) {
      _activities = cachedEntry.data
          .map((item) => Activity.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      _lastFetchTime = cachedEntry.timestamp;

      if (kDebugMode) {
        debugPrint('📅 Loaded ${_activities.length} activities from cache');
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
    await fetchActivities(forceRefresh: false);
  }

  /// Fetch activities from API with cache support
  Future<void> fetchActivities({
    bool forceRefresh = false,
    Map<String, String>? filters,
  }) async {
    // Check cache first if not forcing refresh
    if (!forceRefresh) {
      final cachedEntry = _cacheService.getCachedActivities();

      if (cachedEntry != null && !cachedEntry.isExpired) {
        _activities = cachedEntry.data
            .map((item) => Activity.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        _lastFetchTime = cachedEntry.timestamp;

        if (kDebugMode) {
          debugPrint(
            '📅 Using cached activities (${cachedEntry.remainingSeconds}s remaining)',
          );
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
        debugPrint('📅 Fetching activities from API...');
      }

      final response = await _apiService.getActivities(filters: filters);

      if (response['success']) {
        final activitiesData = response['data'] as List<dynamic>? ?? [];
        _activities = activitiesData
            .map((item) => Activity.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        _lastFetchTime = DateTime.now();
        _errorMessage = null;

        // Cache the data
        await _cacheService.cacheActivities(activitiesData);

        // Schedule reminders for activities
        await _reminderService.scheduleRemindersForActivities(_activities);

        if (kDebugMode) {
          debugPrint('✅ Fetched and cached ${_activities.length} activities');
        }
      } else {
        _errorMessage = response['message'] ?? 'Failed to fetch activities';

        if (kDebugMode) {
          debugPrint('❌ Failed to fetch activities: $_errorMessage');
        }

        // If we have cached data (even expired), use it as fallback
        final cachedEntry = _cacheService.getCachedActivities();
        if (cachedEntry != null && _activities.isEmpty) {
          _activities = cachedEntry.data
              .map((item) => Activity.fromJson(Map<String, dynamic>.from(item)))
              .toList();
          _lastFetchTime = cachedEntry.timestamp;

          if (kDebugMode) {
            debugPrint('📅 Using stale cache as fallback');
          }
        }
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';

      if (kDebugMode) {
        debugPrint('❌ Error fetching activities: $e');
      }

      // Use cached data as fallback
      final cachedEntry = _cacheService.getCachedActivities();
      if (cachedEntry != null && _activities.isEmpty) {
        _activities = cachedEntry.data
            .map((item) => Activity.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        _lastFetchTime = cachedEntry.timestamp;

        if (kDebugMode) {
          debugPrint('📅 Using cached data due to network error');
        }
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Refresh activities (force fetch from API)
  Future<void> refresh() async {
    await fetchActivities(forceRefresh: true);
  }

  /// Clear activities and cache
  Future<void> clearActivities() async {
    _activities = [];
    _lastFetchTime = null;
    _errorMessage = null;
    await _cacheService.deleteCache(CacheConfig.activitiesKey);
    notifyListeners();

    if (kDebugMode) {
      debugPrint('📅 Activities cleared');
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}


