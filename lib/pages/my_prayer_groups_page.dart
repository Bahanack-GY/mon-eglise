import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../utils/error_handler.dart';
import 'church_details_backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyPrayerGroupsPage extends StatefulWidget {
  const MyPrayerGroupsPage({super.key});

  @override
  State<MyPrayerGroupsPage> createState() => _MyPrayerGroupsPageState();
}

class _MyPrayerGroupsPageState extends State<MyPrayerGroupsPage> {
  List<dynamic> _prayerGroups = [];
  List<dynamic> _filteredPrayerGroups = [];
  bool _isLoading = true;
  String? _errorMessage;
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPrayerGroups();
    _searchController.addListener(_filterPrayerGroups);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterPrayerGroups() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredPrayerGroups = List.from(_prayerGroups);
      } else {
        _filteredPrayerGroups = _prayerGroups.where((group) {
          final name = group['name']?.toString().toLowerCase() ?? '';
          final location = group['location']?.toString().toLowerCase() ?? '';

          return name.contains(query) || location.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _loadPrayerGroups() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.get('/subscriptions/my-favorites');

      if (response['success'] && response['data'] != null) {
        final subscriptions = response['data'] as List<dynamic>;
        setState(() {
          // Filter to only get PRAYER_GROUP types
          _prayerGroups = subscriptions
              .map((sub) => sub['church'])
              .where((church) => church['type'] == 'PRAYER_GROUP')
              .toList();
          _filteredPrayerGroups = List.from(_prayerGroups);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Failed to load prayer groups';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading prayer groups: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _unsubscribeFromGroup(
    String groupId,
    String groupName,
    LanguageProvider languageProvider,
  ) async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDark = themeProvider.isDarkMode(context);

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1B263B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                languageProvider.translate('confirm_unfollow'),
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          languageProvider.translate('unfollow_confirmation_message'),
          style: TextStyle(
            color: isDark ? Colors.grey[300] : Colors.grey[700],
            fontSize: 15,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              languageProvider.translate('cancel'),
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              languageProvider.translate('unfollow'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading indicator
    if (mounted) {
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
              const SizedBox(width: 16),
              Text(languageProvider.translate('unfollowing')),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    try {
      final response = await _apiService.delete(
        '/subscriptions/church/$groupId',
      );

      if (!mounted) return;

      if (response['success']) {
        // Remove from list
        setState(() {
          _prayerGroups.removeWhere((group) => group['id'] == groupId);
          _filteredPrayerGroups.removeWhere((group) => group['id'] == groupId);
        });

        // Check if this was the selected church (even if it's a prayer group logic)
        final prefs = await SharedPreferences.getInstance();
        final selectedChurchId = prefs.getString('selected_church_id');
        if (selectedChurchId == groupId) {
          // We might not need to reset selected church if it's strictly a prayer group,
          // but keeping logic consistent just in case user selected it somehow.
          // For now, if a prayer group WAS selected as "current church", we remove it.
          await prefs.remove('selected_church_id');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                languageProvider.translate('successfully_unfollowed'),
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ErrorHandler.showApiError(context, response);
        }
      }
    } catch (e) {
      debugPrint('Error unfollowing group: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ErrorHandler.showNetworkError(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF8F9FA),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          languageProvider.translate('my_prayer_groups'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDark
            ? const Color(0xFF1B263B)
            : const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 16,
              ),
              decoration: InputDecoration(
                hintText: languageProvider.translate(
                  'search_by_name_or_location',
                ),
                hintStyle: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[500],
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: isDark ? Colors.grey[400] : Colors.grey[500],
                ),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, child) {
                    return value.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[500],
                            ),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                        : const SizedBox.shrink();
                  },
                ),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF0D1B2A)
                    : Colors.white.withValues(alpha: 0.9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(isDark, languageProvider),
    );
  }

  Widget _buildBody(bool isDark, LanguageProvider languageProvider) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: isDark ? Colors.white : const Color(0xFF125777),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadPrayerGroups,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF125777),
                foregroundColor: Colors.white,
              ),
              child: Text(languageProvider.translate('retry')),
            ),
          ],
        ),
      );
    }

    if (_prayerGroups.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.groups_outlined,
              size: 80,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('no_prayer_groups_subscribed'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              languageProvider.translate('no_prayer_groups_subscribed_message'),
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (_filteredPrayerGroups.isEmpty && _searchController.text.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('no_results_found'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              languageProvider.translate('no_results_found_message'),
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPrayerGroups,
      color: const Color(0xFF125777),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredPrayerGroups.length,
        itemBuilder: (context, index) {
          final group = _filteredPrayerGroups[index];
          return _buildGroupCard(group, isDark, languageProvider);
        },
      ),
    );
  }

  Widget _buildGroupCard(
    Map<String, dynamic> group,
    bool isDark,
    LanguageProvider languageProvider,
  ) {
    final groupName = group['name']?.toString() ?? 'Unknown Group';
    final groupLocation = group['location']?.toString() ?? '';
    final groupId = group['id']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? const Color(0xFF1B263B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: InkWell(
        onTap: () {
          if (groupId.isEmpty) {
            debugPrint('⚠️ Error: Group ID is empty, cannot navigate');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(languageProvider.translate('error_occurred')),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }

          debugPrint('👉 Navigating to ChurchDetailsBackend with id: $groupId');
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChurchDetailsBackend(churchId: groupId),
            ),
          ).then((result) {
            // Reload if group was unfollowed
            if (result == 'unfollowed') {
              _loadPrayerGroups();
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Group Icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF125777).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.groups,
                  color: const Color(0xFF125777),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              // Group Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    if (groupLocation.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              groupLocation,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              // Unsubscribe Button
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _unsubscribeFromGroup(groupId, groupName, languageProvider);
                },
                color: Colors.red,
                tooltip: languageProvider.translate('unfollow'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
