import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../providers/activity_provider.dart';
import '../models/activity.dart';
import 'package:intl/intl.dart';

class ActivitiesPage extends StatefulWidget {
  const ActivitiesPage({super.key});

  @override
  State<ActivitiesPage> createState() => _ActivitiesPageState();
}

class _ActivitiesPageState extends State<ActivitiesPage>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  late TabController _tabController;
  ActivityType? _selectedFilter;
  // final _filtersKey = GlobalKey();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_handleTabChange);

    // Initialize activities provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ActivityProvider>(context, listen: false);
      provider.init();
      // _showTutorial();
    });
  }

  // void _showTutorial() {
  //   final languageProvider = Provider.of<LanguageProvider>(
  //     context,
  //     listen: false,
  //   );
  //   TutorialService().showActivitiesTour(
  //     context: context,
  //     filtersKey: _filtersKey, // Removed
  //     languageProvider: languageProvider,
  //   );
  // }

  void _handleTabChange() {
    if (!_tabController.indexIsChanging && mounted) {
      setState(() {
        switch (_tabController.index) {
          case 0:
            _selectedFilter = null; // All
            break;
          case 1:
            _selectedFilter = ActivityType.prayerRecall;
            break;
          case 2:
            _selectedFilter = ActivityType.verse;
            break;
          case 3:
            _selectedFilter = ActivityType.onlinePrayer;
            break;
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          languageProvider.translate('activities'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDark
            ? const Color(0xFF1B263B)
            : const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48.0),
          child: Container(
            // key: _filtersKey,
            child: TabBar(
              controller: _tabController,
              tabAlignment: TabAlignment.start,
              isScrollable: true,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: [
                Tab(text: languageProvider.translate('all')),
                Tab(text: languageProvider.translate('prayer')),
                Tab(text: languageProvider.translate('verse')),
                Tab(text: languageProvider.translate('online_prayer')),
              ],
            ),
          ),
        ),
      ),
      body: Consumer<ActivityProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.activities.isEmpty) {
            return Center(
              child: CircularProgressIndicator(
                color: isDark ? Colors.white : const Color(0xFF125777),
              ),
            );
          }

          if (provider.errorMessage != null && provider.activities.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: isDark ? Colors.white70 : Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    provider.errorMessage!,
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.grey,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => provider.refresh(),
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

          List<Activity> filteredActivities = _selectedFilter == null
              ? provider.activities
              : provider.activities
                    .where((a) => a.type == _selectedFilter)
                    .toList();

          // Sort by date (newest first, then by scheduled date if available)
          filteredActivities.sort((a, b) {
            final aDate = a.scheduledAt ?? a.createdAt;
            final bDate = b.scheduledAt ?? b.createdAt;
            return bDate.compareTo(aDate);
          });

          if (filteredActivities.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_note_outlined,
                    size: 64,
                    color: isDark ? Colors.white70 : Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    languageProvider.translate('no_activities'),
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => provider.refresh(),
            color: const Color(0xFF125777),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredActivities.length,
              itemBuilder: (context, index) {
                final activity = filteredActivities[index];
                return _buildActivityCard(activity, isDark, languageProvider);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildActivityCard(
    Activity activity,
    bool isDark,
    LanguageProvider languageProvider,
  ) {
    final color = Color(activity.colorValue);
    final isUpcoming = activity.isUpcoming;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      height: 150, // Fixed height for consistent look
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Background Image
            Positioned.fill(
              child: Image.asset(activity.iconPath, fit: BoxFit.cover),
            ),
            // Color Overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [color.withOpacity(0.9), color.withOpacity(0.7)],
                  ),
                ),
              ),
            ),
            // Content
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () =>
                    _showActivityDetails(activity, isDark, languageProvider),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      // Left Section: Title and Time
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              activity.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (activity.churchName != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                activity.churchName!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  activity.meetingDate != null
                                      ? Icons.event
                                      : Icons.access_time,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  activity.meetingDate != null
                                      ? DateFormat(
                                          'MMM dd • HH:mm',
                                        ).format(activity.meetingDate!)
                                      : '${activity.reminderTime}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Right Section: Visual Element (Optional, simply spacing or an arrow)
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Upcoming Badge
            if (isUpcoming)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    languageProvider.translate('upcoming').toUpperCase(),
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showActivityDetails(
    Activity activity,
    bool isDark,
    LanguageProvider languageProvider,
  ) {
    final color = Color(activity.colorValue);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B263B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Custom Header with Image Background
            Stack(
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    image: DecorationImage(
                      image: AssetImage(activity.iconPath),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    color: color.withOpacity(0.85),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      if (activity.churchName != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          activity.churchName!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  top: 24,
                  right: 24,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withOpacity(0.2),
                    ),
                  ),
                ),
              ],
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.content,
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark ? Colors.white70 : Colors.black87,
                        height: 1.6,
                      ),
                    ),
                    if (activity.verseReference != null) ...[
                      const SizedBox(height: 24),
                      Container(
                        child: Row(
                          children: [
                            Icon(Icons.book, color: color, size: 24),
                            const SizedBox(width: 12),
                            Text(
                              activity.verseReference!,
                              style: TextStyle(
                                color: color,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (activity.meetingDate != null) ...[
                      const SizedBox(height: 24),
                      _buildDetailRow(
                        Icons.event,
                        languageProvider.translate('date'),
                        DateFormat(
                          'EEEE, MMMM dd, yyyy • HH:mm',
                        ).format(activity.meetingDate!),
                        isDark,
                      ),
                    ],
                    if (activity.reminderTime != null) ...[
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        Icons.access_time,
                        languageProvider.translate('reminder_time'),
                        activity.reminderTime!,
                        isDark,
                      ),
                    ],
                    if (activity.meetingLink != null) ...[
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () => _launchMeetingLink(activity.meetingLink!),
                        child: _buildDetailRow(
                          Icons.video_call,
                          languageProvider.translate('meeting_link'),
                          activity.meetingLink!,
                          isDark,
                          isLink: true,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Divider(color: isDark ? Colors.white24 : Colors.grey[300]),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      Icons.person,
                      languageProvider.translate('created_by'),
                      activity.createdByName ?? 'Unknown',
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildDetailRow(
                      Icons.calendar_today,
                      languageProvider.translate('created_at'),
                      DateFormat(
                        'MMM dd, yyyy • HH:mm',
                      ).format(activity.createdAt),
                      isDark,
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value,
    bool isDark, {
    bool isLink = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: isDark ? Colors.white70 : Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : Colors.grey[500],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: isLink
                      ? Color(0xFF125777)
                      : (isDark ? Colors.white : Colors.black87),
                  fontWeight: isLink ? FontWeight.w600 : FontWeight.normal,
                  decoration: isLink ? TextDecoration.underline : null,
                ),
              ),
            ],
          ),
        ),
        if (isLink) Icon(Icons.open_in_new, size: 16, color: Color(0xFF125777)),
      ],
    );
  }

  Future<void> _launchMeetingLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open link: $url'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
