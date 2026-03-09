import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cache configuration constants
class CacheConfig {
  // Cache durations
  static const Duration userDataDuration = Duration(hours: 24);
  static const Duration announcementsDuration = Duration(minutes: 5);
  static const Duration questsDuration = Duration(minutes: 15);
  static const Duration activitiesDuration = Duration(minutes: 10);
  static const Duration churchDataDuration = Duration(minutes: 30);
  static const Duration subscriptionsDuration = Duration(minutes: 30);

  // Cache keys
  static const String userDataKey = 'cache_user_data';
  static const String announcementsKey = 'cache_announcements';
  static const String questsKey = 'cache_quests';
  static const String activitiesKey = 'cache_activities';
  static const String churchesKey = 'cache_churches';
  static const String subscriptionsKey = 'cache_subscriptions';

  // Timestamp suffix
  static const String timestampSuffix = '_timestamp';

  // Cache version (increment when data structure changes)
  static const int cacheVersion = 1;
  static const String versionKey = 'cache_version';
}

/// Cache entry model
class CacheEntry<T> {
  final T data;
  final DateTime timestamp;
  final Duration validDuration;

  CacheEntry({
    required this.data,
    required this.timestamp,
    required this.validDuration,
  });

  bool get isExpired {
    final now = DateTime.now();
    return now.difference(timestamp) > validDuration;
  }

  Duration get timeUntilExpiration {
    final now = DateTime.now();
    final expiryTime = timestamp.add(validDuration);
    return expiryTime.difference(now);
  }

  int get remainingSeconds {
    final remaining = timeUntilExpiration;
    return remaining.isNegative ? 0 : remaining.inSeconds;
  }
}

/// Service for caching application data with smart invalidation
class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  SharedPreferences? _prefs;

  /// Initialize the cache service
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _checkCacheVersion();
    if (kDebugMode) {
      debugPrint('📦 Cache Service initialized');
    }
  }

  /// Check cache version and clear if outdated
  Future<void> _checkCacheVersion() async {
    final currentVersion = _prefs?.getInt(CacheConfig.versionKey) ?? 0;
    if (currentVersion != CacheConfig.cacheVersion) {
      if (kDebugMode) {
        debugPrint('📦 Cache version mismatch, clearing cache');
      }
      await clearAll();
      await _prefs?.setInt(CacheConfig.versionKey, CacheConfig.cacheVersion);
    }
  }

  /// Get SharedPreferences instance
  SharedPreferences get _preferences {
    if (_prefs == null) {
      throw Exception('CacheService not initialized. Call init() first.');
    }
    return _prefs!;
  }

  /// Save data to cache with timestamp
  Future<bool> setCache({
    required String key,
    required dynamic data,
    Duration? customDuration,
  }) async {
    try {
      final jsonString = json.encode(data);
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final success = await Future.wait([
        _preferences.setString(key, jsonString),
        _preferences.setInt('$key${CacheConfig.timestampSuffix}', timestamp),
      ]).then((results) => results.every((r) => r));

      if (kDebugMode && success) {
        debugPrint('📦 Cache saved: $key');
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Cache save error for $key: $e');
      }
      return false;
    }
  }

  /// Get cached data with expiration check
  CacheEntry<T>? getCache<T>({
    required String key,
    required Duration validDuration,
    required T Function(dynamic) fromJson,
  }) {
    try {
      final jsonString = _preferences.getString(key);
      final timestamp = _preferences.getInt(
        '$key${CacheConfig.timestampSuffix}',
      );

      if (jsonString == null || timestamp == null) {
        if (kDebugMode) {
          debugPrint('📦 Cache miss: $key');
        }
        return null;
      }

      final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final data = json.decode(jsonString);
      final T parsedData = fromJson(data);

      final entry = CacheEntry<T>(
        data: parsedData,
        timestamp: cachedTime,
        validDuration: validDuration,
      );

      if (entry.isExpired) {
        if (kDebugMode) {
          debugPrint('📦 Cache expired: $key');
        }
        // Don't delete here, let caller decide if they want to use stale data
        return entry;
      }

      if (kDebugMode) {
        debugPrint(
          '📦 Cache hit: $key (expires in ${entry.remainingSeconds}s)',
        );
      }

      return entry;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Cache read error for $key: $e');
      }
      return null;
    }
  }

  /// Check if cache exists and is valid
  bool isCacheValid(String key, Duration validDuration) {
    final timestamp = _preferences.getInt('$key${CacheConfig.timestampSuffix}');
    if (timestamp == null) return false;

    final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    return now.difference(cachedTime) <= validDuration;
  }

  /// Delete specific cache entry
  Future<bool> deleteCache(String key) async {
    try {
      await Future.wait([
        _preferences.remove(key),
        _preferences.remove('$key${CacheConfig.timestampSuffix}'),
      ]);

      if (kDebugMode) {
        debugPrint('📦 Cache deleted: $key');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Cache delete error for $key: $e');
      }
      return false;
    }
  }

  /// Clear all cache
  Future<bool> clearAll() async {
    try {
      await _preferences.clear();
      // Restore cache version
      await _preferences.setInt(
        CacheConfig.versionKey,
        CacheConfig.cacheVersion,
      );

      if (kDebugMode) {
        debugPrint('📦 All cache cleared');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Cache clear error: $e');
      }
      return false;
    }
  }

  /// Clear expired cache entries
  Future<void> clearExpired() async {
    final keys = _preferences.getKeys();
    final timestampKeys = keys.where(
      (key) => key.endsWith(CacheConfig.timestampSuffix),
    );

    for (final timestampKey in timestampKeys) {
      final dataKey = timestampKey.replaceAll(CacheConfig.timestampSuffix, '');
      final timestamp = _preferences.getInt(timestampKey);

      if (timestamp != null) {
        // Check against maximum duration (use user data as longest)
        final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        final now = DateTime.now();

        if (now.difference(cachedTime) > CacheConfig.userDataDuration) {
          await deleteCache(dataKey);
        }
      }
    }

    if (kDebugMode) {
      debugPrint('📦 Expired cache entries cleared');
    }
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    final keys = _preferences.getKeys();
    final dataKeys = keys.where(
      (key) =>
          !key.endsWith(CacheConfig.timestampSuffix) &&
          key != CacheConfig.versionKey,
    );

    final stats = <String, dynamic>{};
    for (final key in dataKeys) {
      final timestamp = _preferences.getInt(
        '$key${CacheConfig.timestampSuffix}',
      );
      if (timestamp != null) {
        final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        stats[key] = {
          'timestamp': cachedTime.toIso8601String(),
          'age_seconds': DateTime.now().difference(cachedTime).inSeconds,
        };
      }
    }

    return stats;
  }

  // ============ Convenience methods for specific data types ============

  /// Cache user data
  Future<bool> cacheUserData(Map<String, dynamic> userData) async {
    return await setCache(key: CacheConfig.userDataKey, data: userData);
  }

  /// Get cached user data
  CacheEntry<Map<String, dynamic>>? getCachedUserData() {
    return getCache<Map<String, dynamic>>(
      key: CacheConfig.userDataKey,
      validDuration: CacheConfig.userDataDuration,
      fromJson: (data) => Map<String, dynamic>.from(data),
    );
  }

  /// Cache announcements
  Future<bool> cacheAnnouncements(List<dynamic> announcements) async {
    return await setCache(
      key: CacheConfig.announcementsKey,
      data: announcements,
    );
  }

  /// Get cached announcements
  CacheEntry<List<dynamic>>? getCachedAnnouncements() {
    return getCache<List<dynamic>>(
      key: CacheConfig.announcementsKey,
      validDuration: CacheConfig.announcementsDuration,
      fromJson: (data) => List<dynamic>.from(data),
    );
  }

  /// Cache quests
  Future<bool> cacheQuests(List<dynamic> quests) async {
    return await setCache(key: CacheConfig.questsKey, data: quests);
  }

  /// Get cached quests
  CacheEntry<List<dynamic>>? getCachedQuests() {
    return getCache<List<dynamic>>(
      key: CacheConfig.questsKey,
      validDuration: CacheConfig.questsDuration,
      fromJson: (data) => List<dynamic>.from(data),
    );
  }

  /// Cache churches
  Future<bool> cacheChurches(List<dynamic> churches) async {
    return await setCache(key: CacheConfig.churchesKey, data: churches);
  }

  /// Get cached churches
  CacheEntry<List<dynamic>>? getCachedChurches() {
    return getCache<List<dynamic>>(
      key: CacheConfig.churchesKey,
      validDuration: CacheConfig.churchDataDuration,
      fromJson: (data) => List<dynamic>.from(data),
    );
  }

  /// Cache subscriptions
  Future<bool> cacheSubscriptions(List<dynamic> subscriptions) async {
    return await setCache(
      key: CacheConfig.subscriptionsKey,
      data: subscriptions,
    );
  }

  /// Get cached subscriptions
  CacheEntry<List<dynamic>>? getCachedSubscriptions() {
    return getCache<List<dynamic>>(
      key: CacheConfig.subscriptionsKey,
      validDuration: CacheConfig.subscriptionsDuration,
      fromJson: (data) => List<dynamic>.from(data),
    );
  }

  /// Cache activities
  Future<bool> cacheActivities(List<dynamic> activities) async {
    return await setCache(key: CacheConfig.activitiesKey, data: activities);
  }

  /// Get cached activities
  CacheEntry<List<dynamic>>? getCachedActivities() {
    return getCache<List<dynamic>>(
      key: CacheConfig.activitiesKey,
      validDuration: CacheConfig.activitiesDuration,
      fromJson: (data) => List<dynamic>.from(data),
    );
  }

  /// Clear all data caches (on logout)
  Future<void> clearDataCaches() async {
    await Future.wait([
      deleteCache(CacheConfig.userDataKey),
      deleteCache(CacheConfig.announcementsKey),
      deleteCache(CacheConfig.questsKey),
      deleteCache(CacheConfig.activitiesKey),
      deleteCache(CacheConfig.churchesKey),
      deleteCache(CacheConfig.subscriptionsKey),
    ]);

    if (kDebugMode) {
      debugPrint('📦 All data caches cleared');
    }
  }
}
