import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../utils/error_handler.dart';
import 'church_details_backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyChurchesPage extends StatefulWidget {
  const MyChurchesPage({super.key});

  @override
  State<MyChurchesPage> createState() => _MyChurchesPageState();
}

class _MyChurchesPageState extends State<MyChurchesPage> {
  List<dynamic> _churches = [];
  List<dynamic> _filteredChurches = [];
  bool _isLoading = true;
  String? _errorMessage;
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadChurches();
    _searchController.addListener(_filterChurches);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterChurches() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredChurches = List.from(_churches);
      } else {
        _filteredChurches = _churches.where((church) {
          final name = church['name']?.toString().toLowerCase() ?? '';
          final location = church['location']?.toString().toLowerCase() ?? '';

          final matchesSearch =
              name.contains(query) || location.contains(query);

          if (!matchesSearch) return false;

          return true;
        }).toList();
      }
    });
  }

  Future<void> _loadChurches() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.get('/subscriptions/my-favorites');

      if (response['success'] && response['data'] != null) {
        final subscriptions = response['data'] as List<dynamic>;
        setState(() {
          // Filter out PRAYER_GROUP types
          _churches = subscriptions
              .map((sub) => sub['church'])
              .where((church) => church['type'] != 'PRAYER_GROUP')
              .toList();
          _filteredChurches = List.from(_churches);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Failed to load churches';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading churches: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _unsubscribeFromChurch(
    String churchId,
    String churchName,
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
        '/subscriptions/church/$churchId',
      );

      if (!mounted) return;

      if (response['success']) {
        // Remove from list
        setState(() {
          _churches.removeWhere((church) => church['id'] == churchId);
          _filteredChurches.removeWhere((church) => church['id'] == churchId);
        });

        // Check if this was the selected church
        final prefs = await SharedPreferences.getInstance();
        final selectedChurchId = prefs.getString('selected_church_id');
        if (selectedChurchId == churchId) {
          // Clear selected church or set to first remaining church
          if (_churches.isNotEmpty) {
            await prefs.setString(
              'selected_church_id',
              _churches.first['id'].toString(),
            );
          } else {
            await prefs.remove('selected_church_id');
          }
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
      debugPrint('Error unfollowing church: $e');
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
          languageProvider.translate('my_churches'),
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
                hintText: languageProvider.translate('search_churches'),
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
              onPressed: _loadChurches,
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

    if (_churches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.church_outlined,
              size: 80,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('no_churches_subscribed'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              languageProvider.translate('no_churches_subscribed_message'),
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

    if (_filteredChurches.isEmpty && _searchController.text.isNotEmpty) {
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
      onRefresh: _loadChurches,
      color: const Color(0xFF125777),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredChurches.length,
        itemBuilder: (context, index) {
          final church = _filteredChurches[index];
          return _buildChurchCard(church, isDark, languageProvider);
        },
      ),
    );
  }

  Widget _buildChurchCard(
    Map<String, dynamic> church,
    bool isDark,
    LanguageProvider languageProvider,
  ) {
    final churchName = church['name']?.toString() ?? 'Unknown Church';
    final churchLocation = church['location']?.toString() ?? '';
    final churchId = church['id']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? const Color(0xFF1B263B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: InkWell(
        onTap: () {
          if (churchId.isEmpty) {
            debugPrint('⚠️ Error: Church ID is empty, cannot navigate');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(languageProvider.translate('error_occurred')),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }

          debugPrint(
            '👉 Navigating to ChurchDetailsBackend with id: $churchId',
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChurchDetailsBackend(churchId: churchId),
            ),
          ).then((result) {
            // Reload if church was unfollowed
            if (result == 'unfollowed') {
              _loadChurches();
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Church Icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF125777).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  (church['type'] == 'PRAYER_GROUP')
                      ? Icons.groups
                      : Icons.church,
                  color: const Color(0xFF125777),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              // Church Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      churchName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    if (church['type'] == 'PRAYER_GROUP')
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF125777).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: const Color(0xFF125777),
                              width: 1,
                            ),
                          ),
                          child: const Text(
                            'Groupe de priere',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF125777),
                            ),
                          ),
                        ),
                      ),
                    if (churchLocation.isNotEmpty) ...[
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
                              churchLocation,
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
                  _unsubscribeFromChurch(
                    churchId,
                    churchName,
                    languageProvider,
                  );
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
