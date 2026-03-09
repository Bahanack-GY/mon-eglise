import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../components/home_header.dart';
import '../components/church_info_card.dart';
import '../components/announcement_card.dart';
import '../components/quest_card.dart';
import '../components/donation_dialog.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import 'church_details_page.dart';
import 'announcement_details_page.dart';
import 'quest_details_page.dart';
import 'notifications_page.dart';
import 'profile_page.dart';

///I left this page here because some times user ask some changes and asks me to rollback, but it is not used in the app.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _refreshTimer;
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _announcements = [];
  List<Map<String, dynamic>> _quests = [];
  bool _isLoadingAnnouncements = false;
  bool _isLoadingQuests = false;
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Load user data for profile picture
    _loadUserData();

    // Initial load
    _loadAnnouncements();
    _loadQuests();

    // Set up auto-refresh every minute (60 seconds)
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _loadAnnouncements();
      _loadQuests();
    });
  }

  /// Load user data for profile picture
  Future<void> _loadUserData() async {
    try {
      final userData = await ApiService().getSavedUserData();
      if (mounted) {
        setState(() {
          _userData = userData;
        });
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  /// Load announcements from API
  Future<void> _loadAnnouncements() async {
    if (_isLoadingAnnouncements) return;

    setState(() {
      _isLoadingAnnouncements = true;
    });

    try {
      final response = await _apiService.getAnnouncements();

      if (response['success'] && mounted) {
        setState(() {
          _announcements = List<Map<String, dynamic>>.from(
            response['data'] ?? [],
          );
          _isLoadingAnnouncements = false;
        });
      } else {
        if (mounted) {
          setState(() {
            _isLoadingAnnouncements = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingAnnouncements = false;
        });
      }
    }
  }

  /// Load quests from API
  Future<void> _loadQuests() async {
    if (_isLoadingQuests) return;

    setState(() {
      _isLoadingQuests = true;
    });

    try {
      final response = await _apiService.getQuests();

      if (response['success'] && mounted) {
        setState(() {
          _quests = List<Map<String, dynamic>>.from(response['data'] ?? []);
          _isLoadingQuests = false;
        });
      } else {
        if (mounted) {
          setState(() {
            _isLoadingQuests = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingQuests = false;
        });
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
      body: Column(
        children: [
          // Header
          HomeHeader(
            userName: _userData?['name']?.split(' ').first ?? 'User',
            profileImageUrl:
                _userData?['profilePicture'] ?? _userData?['avatar'],
            onNotificationTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsPage(),
                ),
              );
            },
            onProfileTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
            unreadCount: 3,
          ),

          // Content
          Expanded(
            child: CustomScrollView(
              slivers: [
                // Church Info Section
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      ChurchInfoCard(
                        churchName: 'Grace Community Church',
                        location: 'New York, NY',
                        memberCount: 500,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ChurchDetailsPage(
                                churchName: 'Grace Community Church',
                                location: 'New York, NY',
                                address: '123 Main Street, New York, NY 10001',
                                phone: '+1 (212) 555-0100',
                                email: 'contact@gracechurch.com',
                                memberCount: 500,
                                isSubscribed: true,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),

                // Tab Bar Section
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverTabBarDelegate(
                    TabBar(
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
                        Tab(text: languageProvider.translate('announcements')),
                        Tab(text: languageProvider.translate('quests')),
                      ],
                    ),
                    isDark: isDark,
                  ),
                ),

                // Tab Content
                SliverFillRemaining(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Announcements Tab
                      _buildAnnouncementsList(),

                      // Quests Tab
                      _buildQuestsList(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the announcements list
  Widget _buildAnnouncementsList() {
    if (_isLoadingAnnouncements && _announcements.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_announcements.isEmpty) {
      return const Center(child: Text('No announcements available'));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      itemCount: _announcements.length,
      itemBuilder: (context, index) {
        final announcement = _announcements[index];

        // Parse date from API response
        DateTime announcementDate;
        try {
          announcementDate = DateTime.parse(
            announcement['createdAt'] ??
                announcement['date'] ??
                DateTime.now().toIso8601String(),
          );
        } catch (e) {
          announcementDate = DateTime.now();
        }

        return AnnouncementCard(
          title: announcement['title'] ?? 'No Title',
          content: announcement['content'] ?? announcement['description'] ?? '',
          date: announcementDate,
          churchName:
              announcement['churchName'] ??
              announcement['church']?['name'] ??
              'Unknown Church',
          imageUrl: announcement['imageUrl'] ?? announcement['image'],
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AnnouncementDetailsPage(
                  title: announcement['title'] ?? 'No Title',
                  content:
                      announcement['content'] ??
                      announcement['description'] ??
                      '',
                  date: announcementDate,
                  churchName:
                      announcement['churchName'] ??
                      announcement['church']?['name'] ??
                      'Unknown Church',
                  imageUrl: announcement['imageUrl'] ?? announcement['image'],
                  eventDate: announcement['eventDate'] != null
                      ? DateTime.parse(announcement['eventDate'])
                      : null,
                  location: announcement['location'] ?? announcement['venue'],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Builds the quests list
  Widget _buildQuestsList() {
    if (_isLoadingQuests && _quests.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_quests.isEmpty) {
      return const Center(child: Text('No quests available'));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      itemCount: _quests.length,
      itemBuilder: (context, index) {
        final quest = _quests[index];

        // Parse dates from API response
        DateTime? deadline;
        DateTime? createdAt;
        try {
          if (quest['deadline'] != null) {
            deadline = DateTime.parse(quest['deadline']);
          }
          if (quest['createdAt'] != null) {
            createdAt = DateTime.parse(quest['createdAt']);
          }
        } catch (e) {
          // Use null if parsing fails
        }

        // Parse amounts
        double targetAmount = (quest['targetAmount'] ?? quest['goal'] ?? 0)
            .toDouble();
        double raisedAmount =
            (quest['raisedAmount'] ??
                    quest['currentAmount'] ??
                    quest['raised'] ??
                    0)
                .toDouble();

        final questId = quest['_id'] ?? quest['id'] ?? '';
        final questTitle = quest['title'] ?? quest['name'] ?? 'No Title';

        return QuestCard(
          title: questTitle,
          description: quest['description'] ?? '',
          targetAmount: targetAmount,
          raisedAmount: raisedAmount,
          type: quest['type'] ?? quest['category'] ?? 'general',
          churchName:
              quest['churchName'] ??
              quest['church']?['name'] ??
              'Unknown Church',
          contributorCount:
              quest['contributorCount'] ?? quest['contributors'] ?? 0,
          deadline: deadline ?? DateTime.now().add(const Duration(days: 30)),
          onContribute: () {
            _showDonationDialog(context, questId, questTitle);
          },
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => QuestDetailsPage(
                  questId: quest['_id'] ?? quest['id'] ?? '',
                  title: quest['title'] ?? quest['name'] ?? 'No Title',
                  description: quest['description'] ?? '',
                  targetAmount: targetAmount,
                  raisedAmount: raisedAmount,
                  type: quest['type'] ?? quest['category'] ?? 'general',
                  churchName:
                      quest['churchName'] ??
                      quest['church']?['name'] ??
                      'Unknown Church',
                  churchLocation:
                      quest['churchLocation'] ??
                      quest['church']?['location'] ??
                      '',
                  contributorCount:
                      quest['contributorCount'] ?? quest['contributors'] ?? 0,
                  deadline: deadline,
                  createdAt: createdAt ?? DateTime.now(),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Shows donation dialog
  Future<void> _showDonationDialog(
    BuildContext context,
    String questId,
    String questTitle,
  ) async {
    // Capture the ScaffoldMessenger before the async gap
    final messenger = ScaffoldMessenger.of(context);

    final result = await showDialog(
      context: context,
      builder: (context) =>
          DonationDialog(questId: questId, questTitle: questTitle),
    );

    // Handle result from donation dialog
    if (!mounted) return;

    if (result != null && result is Map) {
      if (result['success'] == true) {
        // Reload quests
        _loadQuests();

        // Show success message if requested
        if (result['showMessage'] == true) {
          messenger.showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Thank you! Your donation has been submitted successfully. God bless you!',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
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
