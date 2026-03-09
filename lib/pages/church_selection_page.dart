import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../utils/error_handler.dart';

/// Church Selection Page
/// Allows users to select a church to join with search and multilingual support
class ChurchSelectionPage extends StatefulWidget {
  final bool isModal;

  const ChurchSelectionPage({super.key, this.isModal = false});

  @override
  State<ChurchSelectionPage> createState() => _ChurchSelectionPageState();
}

class _ChurchSelectionPageState extends State<ChurchSelectionPage> {
  List<dynamic> _churches = [];
  List<dynamic> _filteredChurches = [];
  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategoryId;
  Set<String> _followedChurchIds = {}; // Track churches user already follows
  bool _isLoading = true;
  bool _isJoining = false;
  String? _errorMessage; // Keep for UI state, but don't show technical details
  String? _selectedChurchId;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFollowedChurches();
    _loadCategories();
    _loadChurches();
    _searchController.addListener(_filterChurches);
  }

  Future<void> _loadCategories() async {
    try {
      final response = await ApiService().get('/church-categories');
      if (response['success'] && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : (data is Map && data['data'] is List ? data['data'] : []);
        if (mounted) {
          setState(() {
            _categories = List<Map<String, dynamic>>.from(
              list.where((c) => c['isActive'] == true).map((c) => {
                'id': c['id']?.toString() ?? '',
                'name': c['name']?.toString() ?? '',
              }),
            );
          });
        }
      }
    } catch (e) {
      debugPrint('⚠️  Error loading categories: $e');
    }
  }

  /// Load churches that user already follows
  Future<void> _loadFollowedChurches() async {
    try {
      final response = await ApiService().get('/subscriptions/my-favorites');
      if (!mounted) return;

      if (response['success'] && response['data'] != null) {
        final subscriptions = response['data'] as List<dynamic>;
        setState(() {
          _followedChurchIds = subscriptions
              .map((sub) => sub['church']?['id']?.toString())
              .where((id) => id != null)
              .cast<String>()
              .toSet();
        });
        debugPrint('📋 User follows ${_followedChurchIds.length} churches');
      }
    } catch (e) {
      debugPrint('⚠️  Error loading followed churches: $e');
      // Continue even if this fails - we'll just show all churches
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterChurches() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      // First filter out churches user already follows
      final availableChurches = _churches.where((church) {
        final churchId = church['id']?.toString();
        return churchId != null && !_followedChurchIds.contains(churchId);
      }).toList();

      // Apply category filter
      final categoryFiltered = _selectedCategoryId == null
          ? availableChurches
          : availableChurches.where((church) {
              final catId = church['category']?['id']?.toString() ?? church['categoryId']?.toString();
              return catId == _selectedCategoryId;
            }).toList();

      // Then apply search filter
      if (query.isEmpty) {
        _filteredChurches = categoryFiltered;
      } else {
        _filteredChurches = categoryFiltered.where((church) {
          final name = (church['name'] ?? '').toString().toLowerCase();
          final location = (church['location'] ?? '').toString().toLowerCase();
          return name.contains(query) || location.contains(query);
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
      // Load all available churches (not just subscribed ones)
      final response = await ApiService().getChurches();
      debugPrint('🔍 Churches API Response: $response');

      if (response['success']) {
        // response['data'] contains the paginated response: {data: [], total, page, ...}
        final paginatedData = response['data'];
        debugPrint('📊 Paginated Data: $paginatedData');

        // Extract the actual array of churches from the 'data' field
        final churchList =
            (paginatedData is Map && paginatedData['data'] is List)
            ? paginatedData['data'] as List
            : [];

        debugPrint('⛪ Church List Length: ${churchList.length}');

        if (!mounted) return;
        setState(() {
          _churches = churchList;
          // Filter out churches user already follows
          _filterChurches();
          _isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ErrorHandler.showLoadingError(context);
        }
      }
    } catch (e) {
      debugPrint('⚠️  Error loading churches: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ErrorHandler.showLoadingError(context);
      }
    }
  }

  Future<void> _switchToChurch(String churchId) async {
    setState(() {
      _isJoining = true;
    });

    try {
      // Subscribe the user to the selected church
      debugPrint('🔔 Subscribing to church: $churchId');
      final response = await ApiService().subscribeToChurch(
        churchId,
        notificationsEnabled: true,
      );

      if (!mounted) return;

      if (response['success']) {
        debugPrint('✅ Successfully subscribed to church');
        // Return true to indicate success and reload data
        Navigator.of(context).pop(true);
      } else {
        debugPrint('Failed to subscribe: ${response['message']}');
        setState(() {
          _isJoining = false;
        });

        // Show specific error message from API
        if (mounted) {
          ErrorHandler.showApiError(context, response);
        }
      }
    } catch (e) {
      debugPrint('Error subscribing to church: $e');
      if (!mounted) return;

      setState(() {
        _isJoining = false;
      });

      // Show network error
      ErrorHandler.showNetworkError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1B2A) : Colors.white,
      appBar: widget.isModal
          ? null
          : AppBar(
              title: Text(languageProvider.translate('select_church')),
              backgroundColor: isDark
                  ? const Color(0xFF1B263B)
                  : const Color(0xFF125777),
              foregroundColor: Colors.white,
            ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.isModal) ...[
              const SizedBox(height: 16),
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  languageProvider.translate('select_church'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                child: Text(
                  languageProvider.translate('select_church_subtitle'),
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1B263B)
                      : const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF415A77).withValues(alpha: 0.3)
                        : Colors.grey.withValues(alpha: 0.2),
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: languageProvider.translate('search_church'),
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
            ),
            // Category Filter Chips
            if (_categories.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildSelectionCategoryChip(null, languageProvider.translate('all'), isDark),
                    ..._categories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildSelectionCategoryChip(
                          cat['id'] as String?,
                          cat['name'] as String,
                          isDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            Expanded(child: _buildContent(isDark, languageProvider)),

            // Join Button
            if (_selectedChurchId != null && !_isJoining)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B263B) : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => _switchToChurch(_selectedChurchId!),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF125777),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        languageProvider.translate('follow'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Loading overlay when joining
            if (_isJoining)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B263B) : Colors.white,
                ),
                child: SafeArea(
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: const Color(0xFF125777),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(bool isDark, LanguageProvider languageProvider) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                languageProvider.translate('error_try_again'),
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadChurches,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF125777),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(languageProvider.translate('retry')),
              ),
            ],
          ),
        ),
      );
    }

    if (_filteredChurches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.church_outlined,
              size: 64,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchController.text.isNotEmpty
                  ? languageProvider.translate('no_churches_found')
                  : languageProvider.translate('no_churches_available'),
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 16,
              ),
            ),
            if (_searchController.text.isNotEmpty) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => _searchController.clear(),
                child: Text(languageProvider.translate('clear_search')),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _filteredChurches.length,
      itemBuilder: (context, index) {
        final church = _filteredChurches[index];
        final isSelected = _selectedChurchId == church['id'];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1B263B) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF125777)
                  : (isDark ? Colors.grey[800]! : Colors.grey[300]!),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: InkWell(
            onTap: () {
              setState(() {
                _selectedChurchId = church['id'];
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Church Icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFF125777),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      (church['type'] == 'PRAYER_GROUP')
                          ? Icons.groups
                          : Icons.church,
                      color: Colors.white,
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
                          church['name'] ??
                              languageProvider.translate('unknown_church'),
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
                              child: Text(
                                'Groupe de priere',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF125777),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 14,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                church['location'] ??
                                    languageProvider.translate(
                                      'unknown_location',
                                    ),
                                style: TextStyle(
                                  fontSize: 14,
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
                    ),
                  ),
                  // Selection indicator
                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF125777),
                      size: 28,
                    )
                  else
                    Icon(
                      Icons.circle_outlined,
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                      size: 28,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelectionCategoryChip(String? categoryId, String label, bool isDark) {
    final isSelected = _selectedCategoryId == categoryId;
    return FilterChip(
      selected: isSelected,
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black87),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
      backgroundColor: isDark ? const Color(0xFF1B263B) : Colors.white,
      selectedColor: const Color(0xFF3bbec7),
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected
              ? Colors.transparent
              : (isDark ? Colors.grey[700]! : Colors.grey[300]!),
        ),
      ),
      onSelected: (bool selected) {
        setState(() {
          _selectedCategoryId = selected ? categoryId : null;
          _filterChurches();
        });
      },
    );
  }
}
