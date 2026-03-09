import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../components/home_header.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../config/routes.dart';
import 'church_selection_page.dart';
import 'church_details_backend.dart';
import 'announcement_detail_page.dart';
import 'quest_detail_page.dart';
import 'payment_status_page.dart';
import '../utils/error_handler.dart';
import '../services/cache_service.dart';
import '../config/environment.dart';

class HomePageNew extends StatefulWidget {
  const HomePageNew({super.key});

  @override
  State<HomePageNew> createState() => _HomePageNewState();
}

class _HomePageNewState extends State<HomePageNew>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;
  PageController? _churchCardPageController;
  int _currentChurchIndex = 0;

  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _userChurch;
  List<dynamic> _announcements = [];
  List<dynamic> _allAnnouncements =
      []; // Store all announcements before filtering
  List<dynamic> _quests = [];
  List<dynamic> _allQuests = []; // Store all quests before filtering
  List<dynamic> _subscribedChurches = []; // Store all subscribed churches
  bool _isLoading = true;
  bool _hasLoadedData = false; // Track if data has been loaded
  String? _errorMessage;

  int _unreadNotificationsCount = 0;

  @override
  bool get wantKeepAlive => true; // Keep this widget alive

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
    // Only load data if not already loaded
    if (!_hasLoadedData) {
      _loadData();
    }
    _loadNotifications();

    // Trigger tour
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _showTutorial();
    // });
  }

  void _handleTabChange() {
    if (!_tabController.indexIsChanging && mounted) {
      setState(() {
        // Update state when tab changes to rebuild sliver content
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _churchCardPageController?.dispose();
    super.dispose();
  }

  Future<void> _loadData({
    bool forceRefresh = false,
    bool isPullToRefresh = false,
  }) async {
    setState(() {
      _isLoading = !isPullToRefresh;
      _errorMessage = null;
    });

    try {
      final cacheService = CacheService();

      // Load user data from cache first, then API
      Map<String, dynamic>? userData;
      if (!forceRefresh) {
        final cachedUser = cacheService.getCachedUserData();
        if (cachedUser != null && !cachedUser.isExpired) {
          userData = cachedUser.data;
          debugPrint('📦 Using cached user data');
        }
      }
      if (userData == null) {
        userData = await ApiService().getSavedUserData();
        if (userData != null) {
          await cacheService.cacheUserData(userData);
        }
      }

      if (!mounted) return;

      setState(() {
        _userData = userData;
      });

      // Check if user belongs to a church
      debugPrint('Fetching user subscriptions...');
      final subscriptionsResponse = await ApiService().get(
        '/subscriptions/my-favorites',
      );

      if (!mounted) return;

      debugPrint(
        'Subscriptions response success: ${subscriptionsResponse['success']}',
      );
      debugPrint('Subscriptions response: ${subscriptionsResponse.toString()}');

      if (subscriptionsResponse['success']) {
        final subscriptions = subscriptionsResponse['data'] as List<dynamic>;

        debugPrint('User has ${subscriptions.length} subscriptions');
        debugPrint('Subscriptions data: $subscriptions');

        if (subscriptions.isEmpty) {
          // User doesn't belong to any church, show selection modal
          debugPrint('Showing church selection modal');
          setState(() {
            _isLoading = false;
          });
          // Show modal after build is complete
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showChurchSelectionModal();
            }
          });
          return;
        }

        // Get user's selected church (from SharedPreferences or first subscription)
        final prefs = await SharedPreferences.getInstance();
        final selectedChurchId = prefs.getString('selected_church_id');

        Map<String, dynamic>? selectedChurch;

        if (selectedChurchId != null) {
          // Try to find the church with the selected ID
          final subscription = subscriptions.firstWhere(
            (sub) => sub['church']['id'] == selectedChurchId,
            orElse: () => subscriptions.first,
          );
          selectedChurch = subscription['church'];

          // If the selected church is no longer in subscriptions, update SharedPreferences
          final isStillSubscribed = subscriptions.any(
            (sub) => sub['church']['id'] == selectedChurchId,
          );
          if (!isStillSubscribed && selectedChurch != null) {
            // Update SharedPreferences with the new church ID
            await prefs.setString('selected_church_id', selectedChurch['id']);
            debugPrint('🔄 Switched to new church: ${selectedChurch['name']}');
          }
        } else {
          // Default to first subscription
          selectedChurch = subscriptions.first['church'];
          // Save the default church to SharedPreferences
          if (selectedChurch != null) {
            await prefs.setString('selected_church_id', selectedChurch['id']);
          }
        }

        debugPrint('User church: $selectedChurch');

        // Store subscribed churches to avoid duplicate calls
        final churchesList = subscriptions.map((s) => s['church']).toList();

        // Find the index of the selected church
        int selectedIndex = 0;
        if (selectedChurch != null) {
          final selectedChurchId = selectedChurch['id'];
          selectedIndex = churchesList.indexWhere(
            (church) => church['id'] == selectedChurchId,
          );
          if (selectedIndex == -1) {
            selectedIndex = 0;
          }
        }

        if (!mounted) return;

        setState(() {
          _userChurch = selectedChurch;
          _subscribedChurches = churchesList;
          _currentChurchIndex = selectedIndex;
        });

        // Initialize or update PageController
        _churchCardPageController?.dispose();
        if (churchesList.length > 1) {
          // Only create PageController if there are multiple churches
          _churchCardPageController = PageController(
            initialPage: selectedIndex,
          );
        } else {
          _churchCardPageController = null;
        }

        // Load church announcements and quests (pass subscriptions to avoid duplicate API call)
        await Future.wait([
          _loadAnnouncements(
            subscriptions: subscriptions,
            forceRefresh: forceRefresh,
          ),
          _loadQuests(subscriptions: subscriptions, forceRefresh: forceRefresh),
        ]);

        // Apply initial filter based on selected church
        if (_userChurch != null) {
          _filterAnnouncements(_userChurch!['id']);
          _filterQuests(_userChurch!['id']);
        }
      } else {
        // API call failed - might be 404 or unauthorized
        // Show church selection modal as fallback
        debugPrint(
          'Subscriptions API failed: ${subscriptionsResponse['message']}',
        );
        setState(() {
          _isLoading = false;
        });
        // Show modal after build is complete
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showChurchSelectionModal();
        });
        return;
      }

      setState(() {
        _isLoading = false;
        _hasLoadedData = true; // Mark data as loaded
      });
    } catch (e) {
      debugPrint('Error in _loadData: $e');
      if (!mounted) return;

      // Show church selection modal on error
      setState(() {
        _isLoading = false;
        _hasLoadedData = true; // Mark as loaded even on error
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showChurchSelectionModal();
        }
      });
    }
  }

  /// Refresh content by reloading all data including subscriptions
  Future<void> _refreshContent() async {
    await _loadData(forceRefresh: true, isPullToRefresh: true);
  }

  Future<void> _loadAnnouncements({
    List<dynamic>? subscriptions,
    bool forceRefresh = false,
  }) async {
    try {
      final cacheService = CacheService();

      // Try cache first if not forcing refresh
      if (!forceRefresh) {
        final cachedAnnouncements = cacheService.getCachedAnnouncements();
        if (cachedAnnouncements != null && !cachedAnnouncements.isExpired) {
          debugPrint(
            '📦 Using cached announcements (${cachedAnnouncements.data.length} items)',
          );
          if (!mounted) return;
          setState(() {
            _allAnnouncements = cachedAnnouncements.data;
            _announcements = cachedAnnouncements.data;
          });
          return;
        }
      }

      // Use provided subscriptions or fetch if not provided
      List<dynamic> subs = subscriptions ?? [];

      if (subs.isEmpty) {
        final subscriptionsResponse = await ApiService().get(
          '/subscriptions/my-favorites',
        );
        if (!subscriptionsResponse['success']) {
          debugPrint('Failed to load subscriptions for announcements');
          return;
        }
        subs = subscriptionsResponse['data'] as List<dynamic>;
      }

      if (subs.isEmpty) return;

      List<dynamic> allAnnouncements = [];

      // Load announcements from all subscribed churches
      for (final subscription in subs) {
        final church = subscription['church'];
        final churchId = church['id'].toString();

        debugPrint('Loading announcements for church: ${church['name']}');

        final response = await ApiService().get(
          '/announcements/church/$churchId',
        );

        if (response['success']) {
          final data = response['data'];
          List<dynamic> churchAnnouncements = [];

          // Handle different response formats
          if (data is List) {
            churchAnnouncements = data;
          } else if (data is Map && data.containsKey('announcements')) {
            churchAnnouncements = data['announcements'] as List<dynamic>;
          }

          // Add church info to each announcement for the badge
          for (var announcement in churchAnnouncements) {
            announcement['_churchName'] = church['name'];
            announcement['_churchId'] = church['id'];
            announcement['_churchImageUrl'] = church['imageUrl'];
          }

          allAnnouncements.addAll(churchAnnouncements);
        }
      }

      // Sort by date (most recent first)
      allAnnouncements.sort((a, b) {
        final dateA =
            DateTime.tryParse(a['createdAt']?.toString() ?? '') ??
            DateTime.now();
        final dateB =
            DateTime.tryParse(b['createdAt']?.toString() ?? '') ??
            DateTime.now();
        return dateB.compareTo(dateA);
      });

      // Cache the announcements
      await cacheService.cacheAnnouncements(allAnnouncements);
      debugPrint(
        '📦 Cached ${allAnnouncements.length} announcements from ${subs.length} churches',
      );

      if (!mounted) return;

      setState(() {
        _allAnnouncements = allAnnouncements;
        _announcements = allAnnouncements; // Initially show all
        // Only update subscribed churches if not already set
        if (_subscribedChurches.isEmpty) {
          _subscribedChurches = subs.map((s) => s['church']).toList();
        }
      });
    } catch (e) {
      debugPrint('Error loading announcements: $e');
    }
  }

  void _filterAnnouncements(String? churchId) {
    setState(() {
      if (churchId == null) {
        // Show all announcements
        _announcements = _allAnnouncements;
      } else {
        // Filter by church
        _announcements = _allAnnouncements
            .where((announcement) => announcement['_churchId'] == churchId)
            .toList();
      }
    });
  }

  void _filterQuests(String? churchId) {
    setState(() {
      if (churchId == null) {
        // Show all quests
        _quests = _allQuests;
      } else {
        // Filter by church
        _quests = _allQuests
            .where((quest) => quest['_churchId'] == churchId)
            .toList();
      }
    });
  }

  Future<void> _loadQuests({
    List<dynamic>? subscriptions,
    bool forceRefresh = false,
  }) async {
    try {
      final cacheService = CacheService();

      // Try cache first if not forcing refresh
      if (!forceRefresh) {
        final cachedQuests = cacheService.getCachedQuests();
        if (cachedQuests != null && !cachedQuests.isExpired) {
          debugPrint(
            '📦 Using cached quests (${cachedQuests.data.length} items)',
          );
          if (!mounted) return;
          setState(() {
            _allQuests = cachedQuests.data;
            _quests = cachedQuests.data;
          });
          return;
        }
      }

      // Use provided subscriptions or fetch if not provided
      List<dynamic> subs = subscriptions ?? [];

      if (subs.isEmpty) {
        final subscriptionsResponse = await ApiService().get(
          '/subscriptions/my-favorites',
        );
        if (!subscriptionsResponse['success']) {
          debugPrint('Failed to load subscriptions for quests');
          return;
        }
        subs = subscriptionsResponse['data'] as List<dynamic>;
      }

      if (subs.isEmpty) return;

      List<dynamic> allQuests = [];

      // Load quests from all subscribed churches
      for (final subscription in subs) {
        final church = subscription['church'];
        final churchId = church['id'].toString();

        debugPrint('Loading campaigns for church: ${church['name']}');

        final response = await ApiService().get('/campaigns/church/$churchId');

        if (response['success']) {
          final data = response['data'];
          List<dynamic> churchQuests = [];

          // Handle different response formats
          if (data is List) {
            churchQuests = data;
          } else if (data is Map && data.containsKey('campaigns')) {
            churchQuests = data['campaigns'] as List<dynamic>;
          }

          // Add church info to each quest for the badge and filtering
          for (var quest in churchQuests) {
            quest['_churchName'] = church['name'];
            quest['_churchId'] = church['id'];
          }

          allQuests.addAll(churchQuests);
        }
      }

      // Sort by progress (active campaigns first, then by progress percentage)
      allQuests.sort((a, b) {
        final aGoal = double.tryParse(a['goalAmount']?.toString() ?? '0') ?? 0;
        final aCurrent =
            double.tryParse(a['currentAmount']?.toString() ?? '0') ?? 0;
        final bGoal = double.tryParse(b['goalAmount']?.toString() ?? '0') ?? 0;
        final bCurrent =
            double.tryParse(b['currentAmount']?.toString() ?? '0') ?? 0;

        final aProgress = aGoal > 0 ? aCurrent / aGoal : 0;
        final bProgress = bGoal > 0 ? bCurrent / bGoal : 0;

        // Sort by progress descending (campaigns closer to goal first)
        return bProgress.compareTo(aProgress);
      });

      // Cache the quests
      await cacheService.cacheQuests(allQuests);
      debugPrint(
        '📦 Cached ${allQuests.length} quests from ${subs.length} churches',
      );

      if (!mounted) return;

      setState(() {
        _allQuests = allQuests;
        _quests = allQuests; // Initially show all
      });
    } catch (e) {
      debugPrint('Error loading quests: $e');
    }
  }

  Future<void> _loadNotifications() async {
    try {
      // Load unread count
      final unreadResponse = await ApiService().getUnreadNotificationsCount();
      if (unreadResponse['success'] && mounted) {
        setState(() {
          _unreadNotificationsCount = unreadResponse['data']?['count'] ?? 0;
        });
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
  }

  void _showChurchSelectionModal() {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => const ChurchSelectionPage(isModal: true),
      ),
    ).then((result) {
      if (result == true && mounted) {
        // User selected a church, reload data
        _loadData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0D1B2A)
            : const Color(0xFFF8F9FA),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0D1B2A)
            : const Color(0xFFF8F9FA),
        body: Center(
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
                onPressed: _loadData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF125777),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF8F9FA),
      body: Column(
        children: [
          // Header
          HomeHeader(
            userName: (_userData?['name']?.split(' ').first ?? 'User')
                .toUpperCase(),
            profileImageUrl:
                _userData?['profilePicture'] ?? _userData?['avatar'],
            onNotificationTap: () async {
              await Navigator.pushNamed(context, AppRoutes.notifications);
              _loadNotifications();
            },
            onProfileTap: () {
              Navigator.pushNamed(context, AppRoutes.profile);
            },
            unreadCount: _unreadNotificationsCount,
          ),

          // Content with Pull-to-Refresh
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshContent,
              color: const Color(0xFF125777),
              child: CustomScrollView(
                slivers: [
                  // Church Info Section
                  if (_userChurch != null)
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          _buildChurchCardSection(isDark),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),

                  // Tab Bar Section
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _SliverTabBarDelegate(
                      TabBar(
                        // key: _tabsKey,
                        controller: _tabController,
                        labelColor: const Color(0xFF125777),
                        unselectedLabelColor: isDark
                            ? Colors.grey[400]
                            : Colors.grey[600],
                        labelStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        indicatorColor: const Color(0xFF125777),
                        indicatorWeight: 3,
                        tabs: [
                          Tab(
                            text: languageProvider.translate('announcements'),
                          ),
                          Tab(text: languageProvider.translate('quests')),
                        ],
                      ),
                      isDark: isDark,
                    ),
                  ),

                  // Filter chips removed as content is now synced with reference card

                  // Filter chips removed as content is now synced with reference card

                  // Tab Content - Announcements or Quests
                  if (_tabController.index == 0)
                    _buildAnnouncementsSliverList(isDark)
                  else
                    _buildQuestsSliverList(isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChurchCardSection(bool isDark) {
    // If user has only one church, show single card
    if (_subscribedChurches.length <= 1) {
      return _buildChurchCard(_userChurch!, isDark);
    }

    // If user has multiple churches, show swipeable PageView
    return Column(
      children: [
        SizedBox(
          height: 245,
          child: PageView.builder(
            controller: _churchCardPageController,
            onPageChanged: (index) async {
              if (index < _subscribedChurches.length) {
                final church = _subscribedChurches[index];
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('selected_church_id', church['id']);

                if (!mounted) return;
                setState(() {
                  _currentChurchIndex = index;
                  _userChurch = church;
                  // Auto-filter content based on visible church
                  _filterAnnouncements(church['id']);
                  _filterQuests(church['id']);
                });
              }
            },
            itemCount: _subscribedChurches.length,
            itemBuilder: (context, index) {
              final church = _subscribedChurches[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _buildChurchCard(church, isDark),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Page indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _subscribedChurches.length,
            (index) => Container(
              width: _currentChurchIndex == index ? 24 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: _currentChurchIndex == index
                    ? const Color(0xFF125777)
                    : (isDark ? Colors.grey[700] : Colors.grey[300]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChurchCard(Map<String, dynamic> church, bool isDark) {
    // Resolve image URL — prepend server base for relative paths
    String? imageUrl =
        church['imageUrl']?.toString() ?? church['image_url']?.toString();
    if (imageUrl != null && imageUrl.startsWith('/uploads')) {
      imageUrl = '${Environment.serverUrl}$imageUrl';
    }

    return GestureDetector(
      onTap: () async {
        if (church['id'] != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('selected_church_id', church['id']);

          if (!mounted) return;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  ChurchDetailsBackend(churchId: church['id']),
            ),
          ).then((result) {
            if (!mounted) return;
            if (result == 'unfollowed') {
              _loadData(forceRefresh: true);
            } else {
              _refreshContent();
            }
          });
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0D4F73),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Full-card image (or placeholder)
              Positioned.fill(
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildChurchCardPlaceholder(),
                      )
                    : _buildChurchCardPlaceholder(),
              ),

              // Gradient overlay — transparent at top, blue at bottom
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.35, 1.0],
                      colors: [
                        Colors.transparent,
                        const Color(0xFF0D3D55).withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                ),
              ),

              // Text at the bottom
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            church['name'] ?? 'My Church',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                color: Colors.white70,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  church['location'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w400,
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
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white70,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChurchCardPlaceholder() {
    return Container(
      color: const Color(0xFF0D4F73),
      child: const Center(
        child: Icon(
          Icons.church,
          color: Colors.white24,
          size: 56,
        ),
      ),
    );
  }

  Widget _buildAnnouncementsSliverList(bool isDark) {
    final hasMultipleChurches = _subscribedChurches.length > 1;

    if (_announcements.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.campaign_outlined,
                size: 64,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'No announcements yet',
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final announcement = _announcements[index];
          final churchName = announcement['_churchName'] ?? '';
          // Only show badge if user has multiple churches
          final showBadge = hasMultipleChurches && churchName.isNotEmpty;
          final churchImageUrl = announcement['_churchImageUrl']?.toString();
          String? imageUrl = announcement['imageUrl']?.toString();

          // Prepend server URL for relative paths
          if (imageUrl != null && imageUrl.startsWith('/uploads')) {
            imageUrl = '${Environment.serverUrl}$imageUrl';
          }

          if (imageUrl == null || imageUrl.isEmpty) {
            imageUrl = churchImageUrl;
          }

          return _buildAnnouncementCard(
            announcement,
            showBadge,
            churchName,
            imageUrl,
            churchImageUrl,
            isDark,
          );
        }, childCount: _announcements.length),
      ),
    );
  }

  Widget _buildAnnouncementCard(
    Map<String, dynamic> announcement,
    bool showBadge,
    String churchName,
    String? imageUrl,
    String? churchImageUrl,
    bool isDark,
  ) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                AnnouncementDetailPage(announcement: announcement),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B263B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey[850]! : Colors.grey[200]!,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              child: Stack(
                children: [
                  if (imageUrl != null && imageUrl.isNotEmpty)
                    Image.network(
                      imageUrl,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // If network image fails, try church image, then asset
                        if (churchImageUrl != null &&
                            churchImageUrl.isNotEmpty &&
                            churchImageUrl != imageUrl) {
                          return Image.network(
                            churchImageUrl,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/images/announcement_fallback_image.png',
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              );
                            },
                          );
                        }
                        return Image.asset(
                          'assets/images/announcement_fallback_image.png',
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        );
                      },
                    )
                  else
                    Image.asset(
                      'assets/images/announcement_fallback_image.png',
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  // Church badge overlay (only show if user belongs to multiple churches)
                  if (showBadge)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF125777),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.church,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              churchName,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Content section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    announcement['title'] ?? 'Announcement',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                      letterSpacing: -0.5,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Content preview
                  Text(
                    announcement['content'] ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      height: 1.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestsSliverList(bool isDark) {
    final hasMultipleChurches = _subscribedChurches.length > 1;
    final languageProvider = Provider.of<LanguageProvider>(context);

    if (_quests.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.track_changes_outlined,
                size: 64,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                languageProvider.translate('no_quests_available'),
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final quest = _quests[index];
          final churchName = quest['_churchName'] ?? '';
          final showBadge = hasMultipleChurches && churchName.isNotEmpty;

          // Campaigns use goalAmount and currentAmount
          final goalAmount = quest['goalAmount'];
          final currentAmount = quest['currentAmount'];
          final contributorsCount = quest['contributorsCount'] ?? 0;
          final questReason =
              quest['reason']?.toString() ??
              quest['description']?.toString() ??
              '';

          double targetAmount = 0;
          double raisedAmount = 0;

          // Safely parse amounts
          if (goalAmount != null) {
            if (goalAmount is num) {
              targetAmount = goalAmount.toDouble();
            } else {
              targetAmount = double.tryParse(goalAmount.toString()) ?? 0;
            }
          }

          if (currentAmount != null) {
            if (currentAmount is num) {
              raisedAmount = currentAmount.toDouble();
            } else {
              raisedAmount = double.tryParse(currentAmount.toString()) ?? 0;
            }
          }

          final progress = targetAmount > 0 ? raisedAmount / targetAmount : 0.0;
          final progressPercentage = (progress * 100).toStringAsFixed(0);

          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => QuestDetailPage(quest: quest),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B263B) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.grey[850]! : Colors.grey[200]!,
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF125777).withValues(alpha: 0.1)
                          : const Color(0xFF125777).withValues(alpha: 0.05),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Church badge and progress percentage row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Church badge (only show if multiple churches)
                            if (showBadge)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF125777),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.church,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      churchName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (!showBadge) const SizedBox.shrink(),
                            // Progress percentage badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF125777,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFF125777),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '$progressPercentage%',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF125777),
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Title
                        Text(
                          quest['title'] ?? 'Quest',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : Colors.black87,
                            height: 1.3,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Quest reason/purpose
                        Text(
                          questReason,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            height: 1.5,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Content Section
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Amount and contributors info
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Raised amount
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  languageProvider.translate('raised'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.grey[500]
                                        : Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${raisedAmount.toStringAsFixed(0)} FCFA',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            // Contributors
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF125777,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.people,
                                    size: 20,
                                    color: Color(0xFF125777),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$contributorsCount',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF125777),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Goal text
                        Text(
                          '${languageProvider.translate('goal')}: ${targetAmount.toStringAsFixed(0)} FCFA',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Progress bar
                        Stack(
                          children: [
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.grey[800]
                                    : Colors.grey[200],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: progress.clamp(0.0, 1.0),
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF125777),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Contribute button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              _showContributeDialog(quest, isDark);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF125777),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.volunteer_activism_outlined,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  languageProvider.translate('contribute_now'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }, childCount: _quests.length),
      ),
    );
  }

  void _showContributeDialog(Map<String, dynamic> quest, bool isDark) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final amountController = TextEditingController();
    final messageController = TextEditingController();
    final phoneController = TextEditingController();

    // Try to get user's saved phone number
    ApiService().getSavedUserData().then((userData) {
      if (userData != null && userData['phone'] != null) {
        phoneController.text = userData['phone'].toString();
      }
    });

    String selectedProvider = 'MTN_MOMO';
    bool isAnonymous = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1B263B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF125777).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.volunteer_activism_outlined,
                  color: Color(0xFF125777),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  languageProvider.translate('contribute_now'),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Campaign title
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF125777).withValues(alpha: 0.1)
                        : const Color(0xFF125777).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.campaign_outlined,
                        color: Color(0xFF125777),
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          quest['title'] ?? 'Campaign',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.grey[300] : Colors.grey[800],
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Amount field
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: languageProvider.translate('amount'),
                    hintText: languageProvider.translate('enter_amount'),
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Icon(
                      Icons.attach_money,
                      color: Color(0xFF125777),
                    ),
                    suffixText: 'FCFA',
                    suffixStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontWeight: FontWeight.w600,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 16),

                // Payment provider dropdown
                DropdownButtonFormField<String>(
                  initialValue: selectedProvider,
                  decoration: InputDecoration(
                    labelText: languageProvider.translate('payment_provider'),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Icon(
                      Icons.payment,
                      color: Color(0xFF125777),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                  dropdownColor: isDark
                      ? const Color(0xFF1B263B)
                      : Colors.white,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'MTN_MOMO',
                      child: Text('MTN Mobile Money'),
                    ),
                    DropdownMenuItem(
                      value: 'ORANGE_MONEY',
                      child: Text('Orange Money'),
                    ),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedProvider = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Phone number field
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    labelText: languageProvider.translate('phone_number'),
                    hintText: '+237XXXXXXXXX',
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Icon(
                      Icons.phone,
                      color: Color(0xFF125777),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 16),

                // Message field (optional)
                TextField(
                  controller: messageController,
                  maxLines: 3,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        '${languageProvider.translate('message')} (${languageProvider.translate('optional')})',
                    hintText: languageProvider.translate(
                      'donation_message_hint',
                    ),
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 50),
                      child: Icon(Icons.message, color: Color(0xFF125777)),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 16),

                // Anonymous checkbox
                InkWell(
                  onTap: () {
                    setDialogState(() {
                      isAnonymous = !isAnonymous;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0D1B2A) : Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isAnonymous,
                          onChanged: (value) {
                            setDialogState(() {
                              isAnonymous = value ?? false;
                            });
                          },
                          activeColor: const Color(0xFF125777),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                languageProvider.translate(
                                  'donate_anonymously',
                                ),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              Text(
                                languageProvider.translate('anonymous_hint'),
                                style: TextStyle(
                                  fontSize: 12,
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
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                languageProvider.translate('cancel'),
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                // Validation
                final amount = amountController.text.trim();
                if (amount.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('please_enter_amount'),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final amountValue = double.tryParse(amount);
                if (amountValue == null || amountValue <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('invalid_amount'),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final phone = phoneController.text.trim();
                if (phone.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('please_enter_phone'),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Capture navigator before closing dialog
                final navigator = Navigator.of(context);

                Navigator.pop(context);

                // Show loading
                setState(() {
                  _isLoading = true;
                });

                try {
                  debugPrint('Creating donation...');
                  debugPrint('   Campaign ID: ${quest['id']}');
                  debugPrint('   Amount: $amountValue FCFA');
                  debugPrint('   Provider: $selectedProvider');
                  debugPrint('   Phone: $phone');
                  debugPrint('   Anonymous: $isAnonymous');

                  final donationBody = {
                    'campaignId': quest['id'],
                    'amount': amountValue,
                    'paymentProvider': selectedProvider,
                    'paymentPhone': phone,
                    'isAnonymous': isAnonymous,
                  };

                  // Add message if provided
                  final message = messageController.text.trim();
                  if (message.isNotEmpty) {
                    donationBody['message'] = message;
                    debugPrint('   Message: $message');
                  }

                  final response = await ApiService().post(
                    '/donations',
                    body: donationBody,
                  );

                  debugPrint('📥 Donation Response: $response');

                  if (response['success'] == true) {
                    setState(() {
                      _isLoading = false;
                    });

                    final data = response['data'];

                    // Safely extract transactionId
                    if (data == null) {
                      debugPrint('❌ Error: Response data is null');
                      if (mounted) {
                        ErrorHandler.showApiError(context, {
                          'success': false,
                          'message':
                              'Invalid response from server. Please contact support.',
                        });
                      }
                      return;
                    }

                    final transactionId = data['transactionId'] as String?;

                    if (transactionId == null || transactionId.isEmpty) {
                      debugPrint(
                        '❌ Error: transactionId is null or empty in response',
                      );
                      debugPrint('   Response data: $data');
                      if (mounted) {
                        ErrorHandler.showApiError(context, {
                          'success': false,
                          'message':
                              'Failed to get transaction ID. Please contact support.',
                        });
                      }
                      return;
                    }

                    debugPrint(
                      '✅ Transaction created successfully: $transactionId',
                    );

                    // Navigate to payment status page
                    if (mounted) {
                      navigator.push(
                        MaterialPageRoute(
                          builder: (context) => PaymentStatusPage(
                            transactionId: transactionId,
                            campaignTitle: quest['title'] ?? 'Campaign',
                            amount: amountValue,
                          ),
                        ),
                      );
                    }
                  } else {
                    debugPrint('❌ Donation failed: ${response['message']}');
                    if (mounted) {
                      ErrorHandler.showApiError(context, response);
                    }
                  }
                } catch (e, stackTrace) {
                  debugPrint('❌ Error making contribution: $e');
                  debugPrint('   Stack trace: $stackTrace');
                  if (mounted) {
                    ErrorHandler.showApiError(context, {
                      'success': false,
                      'message': 'Failed to process donation. ${e.toString()}',
                    });
                  }
                } finally {
                  if (mounted) {
                    setState(() {
                      _isLoading = false;
                    });
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF125777),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.volunteer_activism_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    languageProvider.translate('contribute'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom delegate for pinned tab bar
class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final bool isDark;

  _SliverTabBarDelegate(this.tabBar, {required this.isDark});

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: isDark ? const Color(0xFF0D1B2A) : const Color(0xFFF8F9FA),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}
