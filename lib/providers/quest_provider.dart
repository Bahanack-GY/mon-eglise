import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';

/// Provider for managing quests with caching
class QuestProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  List<Map<String, dynamic>> _quests = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastFetchTime;

  List<Map<String, dynamic>> get quests => _quests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastFetchTime => _lastFetchTime;

  /// Initialize provider with cached data
  Future<void> init() async {
    // Load from cache first
    final cachedEntry = _cacheService.getCachedQuests();

    if (cachedEntry != null) {
      _quests = List<Map<String, dynamic>>.from(
        cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
      );
      _lastFetchTime = cachedEntry.timestamp;

      if (kDebugMode) {
        debugPrint('🎯 Loaded ${_quests.length} quests from cache');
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
    await fetchQuests(forceRefresh: false);
  }

  /// Fetch quests from API with cache support
  Future<void> fetchQuests({
    bool forceRefresh = false,
    Map<String, String>? filters,
  }) async {
    // Check cache first if not forcing refresh
    if (!forceRefresh) {
      final cachedEntry = _cacheService.getCachedQuests();

      if (cachedEntry != null && !cachedEntry.isExpired) {
        _quests = List<Map<String, dynamic>>.from(
          cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
        );
        _lastFetchTime = cachedEntry.timestamp;

        if (kDebugMode) {
          debugPrint('🎯 Using cached quests (${cachedEntry.remainingSeconds}s remaining)');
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
        debugPrint('🎯 Fetching quests from API...');
      }

      final response = await _apiService.getQuests(filters: filters);

      if (response['success']) {
        _quests = List<Map<String, dynamic>>.from(
          response['data']?.map((item) => Map<String, dynamic>.from(item)) ?? [],
        );
        _lastFetchTime = DateTime.now();
        _errorMessage = null;

        // Cache the data
        await _cacheService.cacheQuests(_quests);

        if (kDebugMode) {
          debugPrint('✅ Fetched and cached ${_quests.length} quests');
        }
      } else {
        _errorMessage = response['message'] ?? 'Failed to fetch quests';

        if (kDebugMode) {
          debugPrint('❌ Failed to fetch quests: $_errorMessage');
        }

        // If we have cached data (even expired), use it as fallback
        final cachedEntry = _cacheService.getCachedQuests();
        if (cachedEntry != null && _quests.isEmpty) {
          _quests = List<Map<String, dynamic>>.from(
            cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
          );
          _lastFetchTime = cachedEntry.timestamp;

          if (kDebugMode) {
            debugPrint('🎯 Using stale cache as fallback');
          }
        }
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';

      if (kDebugMode) {
        debugPrint('❌ Error fetching quests: $e');
      }

      // Use cached data as fallback
      final cachedEntry = _cacheService.getCachedQuests();
      if (cachedEntry != null && _quests.isEmpty) {
        _quests = List<Map<String, dynamic>>.from(
          cachedEntry.data.map((item) => Map<String, dynamic>.from(item)),
        );
        _lastFetchTime = cachedEntry.timestamp;

        if (kDebugMode) {
          debugPrint('🎯 Using cached data due to network error');
        }
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Refresh quests (force fetch from API)
  Future<void> refresh() async {
    await fetchQuests(forceRefresh: true);
  }

  /// Contribute to a quest
  Future<Map<String, dynamic>> contributeToQuest(String questId, double amount) async {
    try {
      final response = await _apiService.contributeToQuest(questId, amount);

      if (response['success']) {
        // Refresh quests after successful contribution
        await refresh();
      }

      return response;
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e',
      };
    }
  }

  /// Clear quests and cache
  Future<void> clearQuests() async {
    _quests = [];
    _lastFetchTime = null;
    _errorMessage = null;
    await _cacheService.deleteCache(CacheConfig.questsKey);
    notifyListeners();

    if (kDebugMode) {
      debugPrint('🎯 Quests cleared');
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
