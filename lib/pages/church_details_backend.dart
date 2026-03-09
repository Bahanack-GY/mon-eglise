import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';
import '../config/routes.dart';
import 'church_selection_page.dart';
import '../utils/error_handler.dart';
import '../config/environment.dart';

/// Church Details Page (Backend Connected)
/// Shows full church information from the database
class ChurchDetailsBackend extends StatefulWidget {
  final String churchId;

  const ChurchDetailsBackend({super.key, required this.churchId});

  @override
  State<ChurchDetailsBackend> createState() => _ChurchDetailsBackendState();
}

class _ChurchDetailsBackendState extends State<ChurchDetailsBackend> {
  Map<String, dynamic>? _churchData;
  int _subscriberCount = 0;
  bool _isLoading = true;
  bool _hasLoadedData = false; // Track if data has been loaded
  String? _errorMessage;
  bool _isSubscribed = false;
  bool _isUnfollowing = false;

  @override
  void initState() {
    super.initState();
    // Only load if not already loaded
    if (!_hasLoadedData) {
      _loadChurchDetails();
    }
  }

  Future<void> _loadChurchDetails({bool forceRefresh = false}) async {
    if (!forceRefresh && _hasLoadedData) {
      debugPrint('⚡ Church details already cached, skipping reload');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('🏛️ Loading church details for ${widget.churchId}...');

      // Fetch all data in parallel for better performance
      final results = await Future.wait([
        ApiService().getChurch(widget.churchId),
        ApiService().get('/subscriptions/church/${widget.churchId}/count'),
        ApiService().get('/subscriptions/my-favorites'),
      ]);

      if (!mounted) return;

      final churchResponse = results[0];
      final countResponse = results[1];
      final myFavoritesResponse = results[2];

      if (churchResponse['success']) {
        final subscriptions = myFavoritesResponse['success']
            ? (myFavoritesResponse['data'] as List<dynamic>)
            : <dynamic>[];

        setState(() {
          _churchData = churchResponse['data'];
          _subscriberCount = countResponse['success']
              ? (countResponse['data']['subscriberCount'] ?? 0)
              : 0;
          _isSubscribed = subscriptions.any(
            (sub) => sub['church']['id'] == widget.churchId,
          );
          _isLoading = false;
          _hasLoadedData = true; // Mark as loaded
        });

        debugPrint('✅ Church details loaded successfully');
      } else {
        setState(() {
          _errorMessage = churchResponse['message'] ?? 'Failed to load church';
          _isLoading = false;
          _hasLoadedData = true; // Mark as loaded even on error
        });
      }
    } catch (e) {
      if (!mounted) return;

      debugPrint('❌ Error loading church details: $e');
      setState(() {
        _errorMessage =
            'error'; // Keep for UI state, but don't show technical details
        _isLoading = false;
        _hasLoadedData = true; // Mark as loaded even on error
      });
    }
  }

  /// Refresh church data manually (pull-to-refresh)
  Future<void> _refreshChurchData() async {
    debugPrint('🔄 Manually refreshing church data...');
    await _loadChurchDetails(forceRefresh: true);
  }

  /// Show confirmation dialog before unfollowing
  Future<void> _unfollowChurch() async {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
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
            Icon(Icons.warning_rounded, color: Colors.red, size: 28),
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

    // If user didn't confirm, return
    if (confirmed != true) return;
    if (!mounted) return;

    // Proceed with unfollowing
    setState(() {
      _isUnfollowing = true;
    });

    try {
      final response = await ApiService().delete(
        '/subscriptions/church/${widget.churchId}',
      );

      if (!mounted) return;

      if (response['success']) {
        // Invalidate caches since subscriptions changed
        final cacheService = CacheService();
        await cacheService.deleteCache(CacheConfig.announcementsKey);
        await cacheService.deleteCache(CacheConfig.questsKey);
        await cacheService.deleteCache(CacheConfig.activitiesKey);
        await cacheService.deleteCache(CacheConfig.subscriptionsKey);
        debugPrint('📦 Cache invalidated after unfollow');

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                languageProvider.translate('successfully_unfollowed'),
              ),
              backgroundColor: Colors.green,
            ),
          );
        }

        // Navigate back to home page after unfollowing
        // Pass 'unfollowed' as result to trigger refresh in home page
        if (mounted) {
          Navigator.of(context).pop('unfollowed');
        }
      } else {
        if (mounted) {
          ErrorHandler.showApiError(context, response);
        }
      }
    } catch (e) {
      debugPrint('Error unfollowing church: $e');
      if (mounted) {
        ErrorHandler.showNetworkError(context);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUnfollowing = false;
        });
      }
    }
  }

  /// Navigate to church selection page to switch churches
  void _switchChurches() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: const ChurchSelectionPage(isModal: true),
        ),
      ),
    ).then((result) async {
      // If a church ID was returned, navigate to that church's details
      if (result != null && result is String && result != widget.churchId) {
        // Save the selected church ID to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('selected_church_id', result);

        // Navigate to the selected church's details page
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ChurchDetailsBackend(churchId: result),
            ),
          );
        }
      }
    });
  }

  /// Navigate to church search page to find and follow another church
  void _searchAnotherChurch() {
    Navigator.pushNamed(context, AppRoutes.churchSearch).then((_) {
      if (!mounted) return;
      // Reload church details when returning from search page
      _loadChurchDetails(forceRefresh: true);
    });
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildErrorView(isDark, languageProvider)
          : _buildContent(isDark, languageProvider),
      bottomNavigationBar: _isSubscribed && !_isLoading
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B263B) : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isUnfollowing ? null : _unfollowChurch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      disabledBackgroundColor: Colors.red.withValues(
                        alpha: 0.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _isUnfollowing
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                              strokeWidth: 2,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.heart_broken,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                languageProvider.translate('unfollow'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildErrorView(bool isDark, LanguageProvider languageProvider) {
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
              onPressed: _loadChurchDetails,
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

  Widget _buildContent(bool isDark, LanguageProvider languageProvider) {
    return RefreshIndicator(
      onRefresh: _refreshChurchData,
      color: const Color(0xFF125777),
      child: CustomScrollView(
        slivers: [
          // App Bar with gradient
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: const Color(0xFF0D3D55),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (value) {
                  if (value == 'switch_churches') {
                    _switchChurches();
                  } else if (value == 'search_church') {
                    _searchAnotherChurch();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'switch_churches',
                    child: Row(
                      children: [
                        const Icon(Icons.swap_horiz, color: Color(0xFF125777)),
                        const SizedBox(width: 12),
                        Text(languageProvider.translate('switch_churches')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'search_church',
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: Color(0xFF125777)),
                        const SizedBox(width: 12),
                        Text(languageProvider.translate('search_and_follow')),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeroBackground(),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stats Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1B263B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          icon: Icons.people,
                          label: languageProvider.translate('members'),
                          value: '$_subscriberCount',
                          isDark: isDark,
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: isDark ? Colors.grey[800] : Colors.grey[300],
                        ),
                        _buildStatItem(
                          icon: Icons.verified,
                          label: languageProvider.translate('status'),
                          value: _churchData?['status'] == 'VERIFIED'
                              ? languageProvider.translate('verified')
                              : _churchData?['status'] ?? '',
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Description Section
                  if (_churchData?['description'] != null &&
                      _churchData!['description'].isNotEmpty) ...[
                    _buildSectionTitle(
                      languageProvider.translate('about'),
                      isDark,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B263B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        _churchData!['description'],
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Location Section
                  _buildSectionTitle(
                    languageProvider.translate('location'),
                    isDark,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1B263B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildInfoRow(
                          icon: Icons.location_city,
                          label: languageProvider.translate('address'),
                          value: _churchData?['address'] ?? 'N/A',
                          isDark: isDark,
                        ),
                        const SizedBox(height: 16),
                        _buildInfoRow(
                          icon: Icons.location_on,
                          label: languageProvider.translate('location'),
                          value: _churchData?['location'] ?? 'N/A',
                          isDark: isDark,
                        ),
                        if (_churchData?['schedules'] != null &&
                            _churchData!['schedules'].isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildInfoRow(
                            icon: Icons.schedule,
                            label: languageProvider.translate('schedules'),
                            value: _churchData!['schedules'],
                            isDark: isDark,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Admin Info Section
                  if (_churchData?['churchAdmin'] != null) ...[
                    _buildSectionTitle(
                      languageProvider.translate('church_admin'),
                      isDark,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B263B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: const Color(0xFF125777),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _churchData!['churchAdmin']['name'] ?? 'N/A',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _churchData!['churchAdmin']['email'] ?? '',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  const SizedBox(height: 80), // Space for bottom button
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBackground() {
    String? imageUrl =
        _churchData?['imageUrl']?.toString() ??
        _churchData?['image_url']?.toString();
    if (imageUrl != null && imageUrl.startsWith('/uploads')) {
      imageUrl = '${Environment.serverUrl}$imageUrl';
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Church image (or placeholder)
        imageUrl != null && imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFF0D4F73),
                  child: const Center(
                    child: Icon(Icons.church, color: Colors.white24, size: 72),
                  ),
                ),
              )
            : Container(
                color: const Color(0xFF0D4F73),
                child: const Center(
                  child: Icon(Icons.church, color: Colors.white24, size: 72),
                ),
              ),

        // Gradient overlay — transparent at top, dark blue at bottom
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.35, 1.0],
              colors: [
                Colors.transparent,
                const Color(0xFF0D3D55).withValues(alpha: 0.95),
              ],
            ),
          ),
        ),

        // Name + location pinned to bottom
        Positioned(
          left: 20,
          right: 20,
          bottom: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _churchData?['name'] ?? '',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _churchData?['location'] ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : Colors.black87,
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Column(
      children: [
        Icon(icon, size: 32, color: const Color(0xFF125777)),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF125777)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[500] : Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
