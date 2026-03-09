import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import 'package:lucide_icons/lucide_icons.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  /// Load notifications from API
  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.getNotifications();

      if (response['success'] && response['data'] != null) {
        final List<dynamic> notificationsData =
            response['data'] as List<dynamic>;

        setState(() {
          _notifications = notificationsData
              .map((notification) => notification as Map<String, dynamic>)
              .toList();
          _isLoading = false;
        });
      } else {
        if (mounted) {
          final languageProvider = Provider.of<LanguageProvider>(
            context,
            listen: false,
          );
          setState(() {
            _errorMessage =
                response['message'] ??
                languageProvider.translate('failed_to_load_notifications');
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        setState(() {
          _errorMessage = languageProvider.translate(
            'error_loading_notifications',
          );
          _isLoading = false;
        });
      }
    }
  }

  /// Format time ago string
  String _formatTimeAgo(DateTime dateTime, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    final isFrench = languageProvider.currentLanguage == 'fr';

    if (difference.inDays > 0) {
      final days = difference.inDays;
      final dayText = days == 1
          ? languageProvider.translate('day')
          : languageProvider.translate('days');
      if (isFrench) {
        return '${languageProvider.translate('ago')} $days $dayText';
      } else {
        return '$days $dayText ${languageProvider.translate('ago')}';
      }
    } else if (difference.inHours > 0) {
      final hours = difference.inHours;
      final hourText = hours == 1
          ? languageProvider.translate('hour')
          : languageProvider.translate('hours');
      if (isFrench) {
        return '${languageProvider.translate('ago')} $hours $hourText';
      } else {
        return '$hours $hourText ${languageProvider.translate('ago')}';
      }
    } else if (difference.inMinutes > 0) {
      final minutes = difference.inMinutes;
      final minuteText = minutes == 1
          ? languageProvider.translate('minute')
          : languageProvider.translate('minutes');
      if (isFrench) {
        return '${languageProvider.translate('ago')} $minutes $minuteText';
      } else {
        return '$minutes $minuteText ${languageProvider.translate('ago')}';
      }
    } else {
      return languageProvider.translate('just_now');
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
          languageProvider.translate('notifications'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDark
            ? const Color(0xFF1B263B)
            : const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_notifications.isNotEmpty &&
              _notifications.any((n) => !n['isRead']))
            TextButton(
              onPressed: () {
                _markAllAsRead();
              },
              child: Text(
                languageProvider.translate('mark_all_read'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: _buildNotificationsList(isDark, languageProvider),
    );
  }

  Widget _buildNotificationsList(
    bool isDark,
    LanguageProvider languageProvider,
  ) {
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
              onPressed: () {
                _loadNotifications();
              },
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

    if (_notifications.isEmpty) {
      return _buildEmptyState(isDark, languageProvider);
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      color: const Color(0xFF125777),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          final sentAt = notification['sentAt'] != null
              ? DateTime.parse(notification['sentAt'] as String)
              : DateTime.parse(notification['createdAt'] as String);

          return _buildNotificationItem(
            isDark: isDark,
            title: notification['title'] as String,
            message: notification['message'] as String,
            time: _formatTimeAgo(sentAt, languageProvider),
            isRead: notification['isRead'] as bool? ?? false,
            type: notification['type'] as String? ?? 'system',
            onTap: () {
              _showNotificationDetails(
                notification,
                index,
                languageProvider,
                isDark,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationItem({
    required bool isDark,
    required String title,
    required String message,
    required String time,
    required bool isRead,
    required String type,
    required VoidCallback onTap,
  }) {
    IconData icon;
    Color iconColor;

    switch (type) {
      case 'contribution':
        icon = LucideIcons.creditCard; // Or coins
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      case 'announcement':
        icon = LucideIcons.megaphone;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      case 'quest':
        icon = LucideIcons.flag;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      case 'system':
        icon = LucideIcons.info;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      default:
        icon = LucideIcons.bell;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
    }

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark
              ? (isRead
                    ? const Color(0xFF1B263B)
                    : const Color(0xFF1B263B).withValues(alpha: 0.8))
              : (isRead ? Colors.white : const Color(0xFFF0F8FF)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isRead
                ? Colors.transparent
                : const Color(0xFF125777).withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: isRead
                                ? FontWeight.w600
                                : FontWeight.w700,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF125777),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[400] : Colors.grey[700],
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: isDark ? Colors.grey[500] : Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[500] : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, LanguageProvider languageProvider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 80,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            languageProvider.translate('no_notifications'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            languageProvider.translate('notifications_empty_message'),
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  void _showNotificationDetails(
    Map<String, dynamic> notification,
    int index,
    LanguageProvider languageProvider,
    bool isDark,
  ) {
    // Mark as read when opening details
    if (!notification['isRead']) {
      _markAsRead(notification['id'] as String, index, languageProvider);
    }

    final sentAt = notification['sentAt'] != null
        ? DateTime.parse(notification['sentAt'] as String)
        : DateTime.parse(notification['createdAt'] as String);
    final type = notification['type'] as String? ?? 'system';
    final title = notification['title'] as String;
    final message = notification['message'] as String;

    // Get icon and color based on type
    IconData icon;
    Color iconColor;

    switch (type) {
      case 'contribution':
        icon = LucideIcons.creditCard;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      case 'announcement':
        icon = LucideIcons.megaphone;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      case 'quest':
        icon = LucideIcons.flag;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      case 'system':
        icon = LucideIcons.info;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
        break;
      default:
        icon = LucideIcons.bell;
        iconColor = isDark ? Colors.white : const Color(0xFF125777);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1B263B) : Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[700] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: iconColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            languageProvider.translate('notification_details'),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatTimeAgo(sentAt, languageProvider),
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey[500]
                                  : Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black87,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Message
                      Text(
                        message,
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Date and time info
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0D1B2A)
                              : Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? Colors.grey[800]!
                                : Colors.grey[200]!,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 20,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    languageProvider.translate('sent_at'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.grey[400]
                                          : Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatDateTime(sentAt, languageProvider),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ],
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
      ),
    );
  }

  String _formatDateTime(DateTime dateTime, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final notificationDate = DateTime(
      dateTime.year,
      dateTime.month,
      dateTime.day,
    );

    if (notificationDate == today) {
      // Today - show time only
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return languageProvider.currentLanguage == 'fr'
          ? "Aujourd'hui à $hour:$minute"
          : 'Today at $hour:$minute';
    } else if (notificationDate == today.subtract(const Duration(days: 1))) {
      // Yesterday
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return languageProvider.currentLanguage == 'fr'
          ? "Hier à $hour:$minute"
          : 'Yesterday at $hour:$minute';
    } else {
      // Other dates - show full date
      final day = dateTime.day.toString().padLeft(2, '0');
      final month = dateTime.month.toString().padLeft(2, '0');
      final year = dateTime.year;
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');

      if (languageProvider.currentLanguage == 'fr') {
        return '$day/$month/$year à $hour:$minute';
      } else {
        return '$month/$day/$year at $hour:$minute';
      }
    }
  }

  Future<void> _markAsRead(
    String notificationId,
    int index,
    LanguageProvider languageProvider,
  ) async {
    if (index < 0 || index >= _notifications.length) return;

    // Optimistically update UI
    setState(() {
      _notifications[index] = {..._notifications[index], 'isRead': true};
    });

    try {
      final response = await _apiService.markNotificationAsRead(notificationId);

      if (!response['success']) {
        // Revert on error
        setState(() {
          _notifications[index] = {..._notifications[index], 'isRead': false};
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response['message'] ??
                    languageProvider.translate('failed_to_mark_read'),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      // Revert on error
      setState(() {
        _notifications[index] = {..._notifications[index], 'isRead': false};
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${languageProvider.translate('error_occurred')}: $e',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );

    // Optimistically update UI
    setState(() {
      _notifications = _notifications
          .map((notification) => {...notification, 'isRead': true})
          .toList();
    });

    try {
      final response = await _apiService.markAllNotificationsAsRead();

      if (!response['success']) {
        // Reload on error
        _loadNotifications();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response['message'] ??
                    languageProvider.translate('failed_to_mark_all_read'),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(languageProvider.translate('all_marked_read')),
              backgroundColor: const Color(0xFF125777),
            ),
          );
        }
      }
    } catch (e) {
      // Reload on error
      _loadNotifications();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${languageProvider.translate('error_occurred')}: $e',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
