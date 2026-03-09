import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/theme_provider.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../services/dio_client.dart';
import '../services/cache_service.dart';
import '../config/routes.dart';
import '../main.dart'; // Import for navigatorKey
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/error_handler.dart';
import '../components/image_picker_modal.dart';
import '../widgets/profile_image.dart';
import 'my_churches_page.dart';
import 'my_prayer_groups_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _userData;

  // Profile picture editing
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  final CacheService _cacheService = CacheService();

  // Tutorial Keys
  // final _editProfileKey = GlobalKey();
  // final _settingsKey = GlobalKey();

  @override
  bool get wantKeepAlive => true; // Keep this widget alive

  @override
  void initState() {
    super.initState();
    // Load cached data immediately, then refresh in background
    _loadCachedData();
    _loadUserData(forceRefresh: false);
    // Check for lost data (Android activity result)
    _checkLostData();

    // Trigger tour
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _showTutorial();
    // });
  }

  // void _showTutorial() {
  //   final languageProvider = Provider.of<LanguageProvider>(
  //     context,
  //     listen: false,
  //   );
  //   TutorialService().showProfileTour(
  //     context: context,
  //     editProfileKey: _editProfileKey, // Removed key
  //     settingsKey: _settingsKey, // Removed key
  //     languageProvider: languageProvider,
  //   );
  // }

  Future<void> _checkLostData() async {
    if (Platform.isAndroid) {
      final LostDataResponse response = await _picker.retrieveLostData();
      if (response.isEmpty) {
        return;
      }
      if (response.file != null) {
        setState(() {
          _selectedImage = File(response.file!.path);
        });
        await _uploadProfilePicture();
      } else {
        debugPrint('Retrieve err: ${response.exception?.code}');
      }
    }
  }

  /// Load cached data immediately (no loading screen)
  void _loadCachedData() {
    try {
      // Load cached user data
      final cachedUserEntry = _cacheService.getCachedUserData();
      if (cachedUserEntry != null) {
        _userData = cachedUserEntry.data;
        debugPrint('📦 Loaded cached user data');
      } else {
        // Fallback to secure storage
        ApiService().getSavedUserData().then((userData) {
          if (mounted && userData != null) {
            setState(() {
              _userData = userData;
            });
          }
        });
      }

      // Load cached subscriptions
      final cachedSubscriptionsEntry = _cacheService.getCachedSubscriptions();
      if (cachedSubscriptionsEntry != null) {
        final subscriptions = cachedSubscriptionsEntry.data;
        _processSubscriptions(subscriptions).catchError((e) {
          debugPrint('❌ Error processing cached subscriptions: $e');
        });
        debugPrint('📦 Loaded cached subscriptions');
      }
    } catch (e) {
      debugPrint('❌ Error loading cached data: $e');
    }
  }

  /// Process subscriptions and set selected church
  Future<void> _processSubscriptions(List<dynamic> subscriptions) async {
    Map<String, dynamic>? userChurch;

    if (subscriptions.isNotEmpty) {
      // Try to get the selected church from preferences
      final prefs = await SharedPreferences.getInstance();
      final selectedChurchId = prefs.getString('selected_church_id');
      debugPrint('💾 Selected church ID from prefs: $selectedChurchId');

      if (selectedChurchId != null) {
        // Find the selected church
        for (final subscription in subscriptions) {
          if (subscription['church']?['id']?.toString() == selectedChurchId) {
            userChurch = subscription['church'];
            debugPrint('✅ Found selected church: ${userChurch?['name']}');
            break;
          }
        }
      }

      // If no church was found (or no selection made), use the first subscription
      if (userChurch == null && subscriptions.isNotEmpty) {
        userChurch = subscriptions.first['church'];
        debugPrint('📍 Using first subscription: ${userChurch?['name']}');
        // Save this as the selected church
        if (userChurch != null && userChurch['id'] != null) {
          await prefs.setString(
            'selected_church_id',
            userChurch['id'].toString(),
          );
        }
      }
    } else {
      debugPrint('⚠️  User has no church subscriptions');
    }

    if (mounted) {
      // _userChurch is no longer used for display
      setState(() {
        // _userChurch = userChurch;
      });
    }
  }

  /// Load user data (with caching support)
  Future<void> _loadUserData({bool forceRefresh = false}) async {
    // If not forcing refresh, check cache first
    if (!forceRefresh) {
      final cachedUserEntry = _cacheService.getCachedUserData();
      final cachedSubscriptionsEntry = _cacheService.getCachedSubscriptions();

      // If we have valid cached data, use it and skip API call
      if (cachedUserEntry != null &&
          !cachedUserEntry.isExpired &&
          cachedSubscriptionsEntry != null &&
          !cachedSubscriptionsEntry.isExpired) {
        debugPrint('📦 Using valid cached data, skipping API call');
        return;
      }
    }

    // Background refresh - no loading state needed

    try {
      // Fetch fresh user data
      final userData = await ApiService().getSavedUserData();

      // Load user's subscribed churches
      final subscriptionsResponse = await ApiService().get(
        '/subscriptions/my-favorites',
      );
      debugPrint('📋 Subscriptions Response: $subscriptionsResponse');

      List<dynamic> subscriptions = [];

      if (subscriptionsResponse['success']) {
        subscriptions = subscriptionsResponse['data'] as List<dynamic>;
        debugPrint('🏛️  User has ${subscriptions.length} subscriptions');

        // Cache subscriptions
        await _cacheService.cacheSubscriptions(subscriptions);
      } else {
        debugPrint(
          '❌ Failed to load subscriptions: ${subscriptionsResponse['message']}',
        );

        // Try to use cached subscriptions if API call failed
        final cachedSubscriptionsEntry = _cacheService.getCachedSubscriptions();
        if (cachedSubscriptionsEntry != null) {
          subscriptions = cachedSubscriptionsEntry.data;
          debugPrint('📦 Using cached subscriptions due to API failure');
        }
      }

      // Process subscriptions to get selected church
      await _processSubscriptions(subscriptions);

      // Update user data
      if (mounted) {
        setState(() {
          _userData = userData;
        });
      }

      // Cache user data if available
      if (userData != null) {
        await _cacheService.cacheUserData(userData);
      }
    } catch (e) {
      debugPrint('❌ Error loading user data: $e');

      // On error, try to use cached data as fallback
      final cachedUserEntry = _cacheService.getCachedUserData();
      final cachedSubscriptionsEntry = _cacheService.getCachedSubscriptions();

      if (cachedUserEntry != null) {
        _userData = cachedUserEntry.data;
      }

      if (cachedSubscriptionsEntry != null) {
        await _processSubscriptions(cachedSubscriptionsEntry.data);
      }

      // Error handled, cached data used as fallback
      if (mounted) {
        setState(() {
          // State updated with cached data
        });
      }
    }
  }

  Future<void> _pickImage() async {
    // Show improved modal bottom sheet to choose source
    final ImageSource? source = await ImagePickerModal.show(context);

    if (source == null) return;

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
        // Upload immediately after selection
        await _uploadProfilePicture();
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageProvider.translate('error_loading_data') ??
                  'Unable to pick image. Please try again.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _uploadProfilePicture() async {
    if (_selectedImage == null) return;

    // Ensure we have a valid name
    final userName = _userData?['name']?.toString().trim();
    if (userName == null || userName.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              Provider.of<LanguageProvider>(
                    context,
                    listen: false,
                  ).translate('name_required') ??
                  'Name is required',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Read image file as bytes and convert to base64
    final imageBytes = await _selectedImage!.readAsBytes();
    final base64Image = base64Encode(imageBytes);

    // Determine MIME type
    String mimeType = 'image/jpeg';
    final extension = _selectedImage!.path.split('.').last.toLowerCase();
    if (extension == 'png') {
      mimeType = 'image/png';
    } else if (extension == 'gif') {
      mimeType = 'image/gif';
    } else if (extension == 'webp') {
      mimeType = 'image/webp';
    }

    // Create data URL format
    final base64DataUrl = 'data:$mimeType;base64,$base64Image';

    // Store original user data for rollback
    final originalUserData = Map<String, dynamic>.from(_userData ?? {});

    // OPTIMISTIC UPDATE: Update UI immediately
    if (mounted) {
      setState(() {
        _userData = {..._userData!, 'profilePicture': base64DataUrl};
        _selectedImage = null; // Clear selected image
      });
    }

    // Update cache optimistically
    await _cacheService.deleteCache('cache_user_data');
    await _cacheService.cacheUserData(_userData!);

    try {
      final dioClient = DioClient();
      final response = await dioClient.dio.patch(
        '/users/profile/me',
        data: {
          'name': userName,
          'phone': _userData?['phone']?.toString().trim(),
          'profilePicture': base64DataUrl,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Success: Reload user data from server to get the latest
        await _loadUserData(forceRefresh: true);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                Provider.of<LanguageProvider>(
                      context,
                      listen: false,
                    ).translate('settings_saved') ??
                    'Settings saved',
              ),
              backgroundColor: const Color(0xFF125777),
            ),
          );
        }
      } else {
        throw Exception('Upload failed');
      }
    } catch (e) {
      debugPrint('Error uploading profile picture: $e');

      // ROLLBACK: Revert optimistic update on error
      if (mounted) {
        setState(() {
          _userData = originalUserData;
          _selectedImage = File(_selectedImage!.path); // Restore selected image
        });
      }

      // Restore original cache
      await _cacheService.deleteCache('cache_user_data');
      if (originalUserData.isNotEmpty) {
        await _cacheService.cacheUserData(originalUserData);
      }

      if (mounted) {
        ErrorHandler.showSavingError(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final languageProvider = Provider.of<LanguageProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    // Always show content, even if data is null (will show defaults)
    final userName = _userData?['name'] ?? 'User';
    final userEmail = _userData?['email'] ?? 'user@example.com';
    final profileImageUrl =
        _userData?['profilePicture'] ?? _userData?['avatar'];

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF5F5F5),
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(CupertinoIcons.back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text(
          languageProvider.translate('profile'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDark
            ? const Color(0xFF1B263B)
            : const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        actions: [
          // Language Toggle Button
          IconButton(
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  languageProvider.isFrench ? 'FR' : 'EN',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(CupertinoIcons.globe, size: 20),
              ],
            ),
            onPressed: () {
              // Toggle between French and English
              languageProvider.setLanguage(
                languageProvider.isFrench ? 'en' : 'fr',
              );
            },
            tooltip: languageProvider.translate('language'),
          ),
          // Theme Toggle Button
          IconButton(
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDark ? CupertinoIcons.moon : CupertinoIcons.sun_max,
                  size: 20,
                ),
                const SizedBox(width: 4),
                const Icon(CupertinoIcons.device_phone_portrait, size: 20),
              ],
            ),
            onPressed: () {
              // Cycle through themes: Light -> Dark -> System -> Light
              if (themeProvider.themeMode == ThemeMode.light) {
                themeProvider.setThemeMode(ThemeMode.dark);
              } else if (themeProvider.themeMode == ThemeMode.dark) {
                themeProvider.setThemeMode(ThemeMode.system);
              } else {
                themeProvider.setThemeMode(ThemeMode.light);
              }
            },
            tooltip: languageProvider.translate('theme'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top blue section with profile
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1B263B)
                    : const Color(0xFF125777),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  // Profile Image
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: ClipOval(
                            child: _selectedImage != null
                                ? Image.file(
                                    _selectedImage!,
                                    fit: BoxFit.cover,
                                    width: 120,
                                    height: 120,
                                  )
                                : ProfileImage(
                                    imageUrl: profileImageUrl?.toString(),
                                    width: 120,
                                    height: 120,
                                    fit: BoxFit.cover,
                                    placeholder: Icon(
                                      CupertinoIcons.person_fill,
                                      size: 80,
                                      color: Colors.grey[400],
                                    ),
                                    errorWidget: Icon(
                                      CupertinoIcons.person_fill,
                                      size: 80,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            // key: _editProfileKey,
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF415A77)
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF1B263B)
                                    : const Color(0xFF125777),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              CupertinoIcons.pencil,
                              size: 18,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF125777),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // User Name
                  Text(
                    userName,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Email
                  Text(
                    userEmail,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? Colors.grey[300]
                          : Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),

            // White content section
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0D1B2A) : Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              transform: Matrix4.translationValues(0, -20, 0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 32,
                ),
                child: Column(
                  children: [
                    // My Churches
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.house,
                      title: languageProvider.translate('my_churches'),
                      // key: _settingsKey,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyChurchesPage(),
                          ),
                        ).then((_) {
                          // Reload data when returning in case user unsubscribed
                          _loadUserData(forceRefresh: true);
                        });
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // My Prayer Groups
                    _buildMenuItem(
                      context,
                      icon: Icons.groups,
                      title: languageProvider.translate('my_prayer_groups'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyPrayerGroupsPage(),
                          ),
                        ).then((_) {
                          // Reload data when returning in case user unsubscribed
                          _loadUserData(forceRefresh: true);
                        });
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // Search & Follow Churches
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.search,
                      title: languageProvider.translate(
                        'search_and_follow_another_church',
                      ),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.churchSearch,
                        ).then((_) {
                          // Reload data when returning in case user subscribed to a new church
                          _loadUserData(forceRefresh: true);
                        });
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // User Details
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.person,
                      title: languageProvider.translate('user_details'),
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.userDetails);
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // My Documents
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.doc_text,
                      title: languageProvider.translate('my_documents'),
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.myDocuments);
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // Change Password
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.lock,
                      title: languageProvider.translate('change_password'),
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.changePassword);
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // Help
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.question_circle,
                      title: languageProvider.translate('help'),
                      onTap: () {
                        _showHelpDialog(context, languageProvider);
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // Share App
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.share,
                      title: languageProvider.translate('share_app'),
                      onTap: () {
                        _showShareDialog(context, languageProvider);
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    // Logout
                    _buildMenuItem(
                      context,
                      icon: CupertinoIcons.square_arrow_right,
                      title: languageProvider.translate('logout'),
                      onTap: () {
                        _showLogoutDialog(context, languageProvider);
                      },
                      isDark: isDark,
                      isLogout: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required bool isDark,
    bool isLogout = false,
    Key? key,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B263B) : const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isLogout
                    ? Colors.red.withValues(alpha: 0.1)
                    : (isDark ? const Color(0xFF415A77) : Colors.white),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 22,
                color: isLogout
                    ? Colors.red
                    : (isDark ? Colors.grey[400] : Colors.grey[600]),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isLogout
                      ? Colors.red
                      : (isDark ? Colors.white : Colors.black87),
                ),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 16,
              color: isLogout
                  ? Colors.red
                  : (isDark ? Colors.grey[500] : Colors.grey[400]),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(
    BuildContext context,
    LanguageProvider languageProvider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('logout')),
        content: Text(languageProvider.translate('logout_confirmation')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              // Get AuthProvider and logout
              final authProvider = context.read<AuthProvider>();
              await authProvider.logout();

              // Navigate to login page using global navigator key
              // This ensures navigation works even if context is no longer valid
              navigatorKey.currentState?.pushNamedAndRemoveUntil(
                AppRoutes.login,
                (route) => false, // Remove all previous routes
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(languageProvider.translate('logout')),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(
    BuildContext context,
    LanguageProvider languageProvider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(
              CupertinoIcons.question_circle,
              color: Color(0xFF125777),
            ),
            const SizedBox(width: 12),
            Text(languageProvider.translate('help')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(languageProvider.translate('help_support_message')),
            const SizedBox(height: 16),
            Text(
              'Email: support@mychurch.com',
              style: TextStyle(color: Colors.grey[700], fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              'Phone: +1 (555) 123-4567',
              style: TextStyle(color: Colors.grey[700], fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final emailUri = Uri.parse('mailto:support@mychurch.com');
              if (await canLaunchUrl(emailUri)) {
                await launchUrl(emailUri);
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('opening_support_chat'),
                      ),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF125777),
              foregroundColor: Colors.white,
            ),
            child: Text(languageProvider.translate('contact_support')),
          ),
        ],
      ),
    );
  }

  Future<void> _showShareDialog(
    BuildContext context,
    LanguageProvider languageProvider,
  ) async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDark = themeProvider.isDarkMode(context);
    final shareMessage = languageProvider.translate('share_message');
    const shareUrl = 'https://mychurch.app';
    final shareText = '$shareMessage\n\n$shareUrl';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B263B) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Title
            Text(
              languageProvider.translate('share_app'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 24),
            // Social Media Options
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSocialButton(
                  context,
                  icon: Icons.chat,
                  label: 'WhatsApp',
                  color: const Color(0xFF25D366),
                  onTap: () => _shareToWhatsApp(shareText),
                  isDark: isDark,
                ),
                _buildSocialButton(
                  context,
                  icon: Icons.facebook,
                  label: 'Facebook',
                  color: const Color(0xFF1877F2),
                  onTap: () => _shareToFacebook(shareText, shareUrl),
                  isDark: isDark,
                ),
                _buildSocialButton(
                  context,
                  icon: Icons.alternate_email,
                  label: 'Twitter',
                  color: const Color(0xFF1DA1F2),
                  onTap: () => _shareToTwitter(shareText, shareUrl),
                  isDark: isDark,
                ),
                _buildSocialButton(
                  context,
                  icon: Icons.email,
                  label: 'Email',
                  color: const Color(0xFFEA4335),
                  onTap: () => _shareToEmail(shareText, languageProvider),
                  isDark: isDark,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // More Options Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await _shareToOtherApps(shareText, languageProvider);
                },
                icon: const Icon(CupertinoIcons.ellipsis),
                label: Text(languageProvider.translate('more_options')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark
                      ? Colors.white
                      : const Color(0xFF125777),
                  side: BorderSide(
                    color: isDark ? Colors.grey[700]! : const Color(0xFF125777),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareToWhatsApp(String text) async {
    Navigator.pop(context);
    final encodedText = Uri.encodeComponent(text);
    final url = Uri.parse('https://wa.me/?text=$encodedText');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      // Fallback to native share
      await Share.share(text);
    }
  }

  Future<void> _shareToFacebook(String text, String url) async {
    Navigator.pop(context);
    final encodedUrl = Uri.encodeComponent(url);
    final fbUrl = Uri.parse(
      'https://www.facebook.com/sharer/sharer.php?u=$encodedUrl',
    );
    if (await canLaunchUrl(fbUrl)) {
      await launchUrl(fbUrl, mode: LaunchMode.externalApplication);
    } else {
      await Share.share('$text\n$url');
    }
  }

  Future<void> _shareToTwitter(String text, String url) async {
    Navigator.pop(context);
    final encodedText = Uri.encodeComponent(text);
    final encodedUrl = Uri.encodeComponent(url);
    final twitterUrl = Uri.parse(
      'https://twitter.com/intent/tweet?text=$encodedText&url=$encodedUrl',
    );
    if (await canLaunchUrl(twitterUrl)) {
      await launchUrl(twitterUrl, mode: LaunchMode.externalApplication);
    } else {
      await Share.share('$text\n$url');
    }
  }

  Future<void> _shareToEmail(
    String text,
    LanguageProvider languageProvider,
  ) async {
    Navigator.pop(context);
    final subject = Uri.encodeComponent(
      languageProvider.translate('share_app'),
    );
    final body = Uri.encodeComponent(text);
    final emailUrl = Uri.parse('mailto:?subject=$subject&body=$body');
    if (await canLaunchUrl(emailUrl)) {
      await launchUrl(emailUrl);
    } else {
      await Share.share(text, subject: languageProvider.translate('share_app'));
    }
  }

  Future<void> _shareToOtherApps(
    String text,
    LanguageProvider languageProvider,
  ) async {
    try {
      await Share.share(text, subject: languageProvider.translate('share_app'));
    } catch (e) {
      debugPrint('Error sharing: $e');
      if (context.mounted) {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageProvider.translate('error_unknown') ??
                  'Unable to share. Please try again.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }
}
