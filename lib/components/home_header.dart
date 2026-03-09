import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../widgets/profile_image.dart';

/// Home Page Header Component
/// Displays a greeting with the user's name and profile picture
/// Includes a notification bell icon
class HomeHeader extends StatelessWidget {
  /// User's name to display in the greeting
  final String userName;

  /// URL or path to the user's profile image
  final String? profileImageUrl;

  /// Callback when notification icon is tapped
  final VoidCallback? onNotificationTap;

  /// Number of unread notifications (optional badge)
  final int? unreadCount;

  /// Callback when profile icon is tapped
  final VoidCallback? onProfileTap;

  const HomeHeader({
    super.key,
    required this.userName,
    this.profileImageUrl,
    this.onNotificationTap,
    this.unreadCount,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 20.0),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B263B) : const Color(0xFFF5F5F5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            // Greeting text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${languageProvider.translate('hello')},',
                    style: TextStyle(
                      fontSize: 20,
                      color: isDark ? Colors.grey[400] : Colors.grey[800],
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$userName!',
                    style: TextStyle(
                      fontSize: 28,
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),

            // Notification bell icon
            if (onNotificationTap != null)
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF415A77) : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: IconButton(
                          icon: const Icon(Icons.notifications_outlined),
                          iconSize: 26,
                          color: const Color(0xFF125777),
                          onPressed: onNotificationTap,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      // Notification badge with count
                      if (unreadCount != null && unreadCount! > 0)
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF125777),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Center(
                              child: Text(
                                unreadCount! > 99
                                    ? '99+'
                                    : unreadCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // Profile picture
            GestureDetector(
              onTap: onProfileTap,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: ProfileImage(
                    imageUrl: profileImageUrl,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    placeholder: _buildDefaultAvatar(),
                    errorWidget: _buildDefaultAvatar(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds a default avatar with the user's initials
  Widget _buildDefaultAvatar() {
    final initials = _getInitials(userName);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF125777).withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Color(0xFF125777),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// Extracts initials from the user's name
  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '?';
    }
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }
}
