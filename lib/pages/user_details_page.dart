import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../services/dio_client.dart';
import '../services/cache_service.dart';
import '../utils/error_handler.dart';
import '../components/image_picker_modal.dart';
import '../widgets/profile_image.dart';

class UserDetailsPage extends StatefulWidget {
  const UserDetailsPage({super.key});

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  // Controllers for edit mode
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  // Track which field is being edited
  String? _editingField;

  // Profile picture
  File? _selectedImage;
  String? _profileImageUrl;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final userData = await ApiService().getSavedUserData();
      if (mounted) {
        setState(() {
          _userData = userData;
          _isLoading = false;
          // Initialize controllers with user data
          _nameController.text = userData?['name'] ?? '';
          _phoneController.text = userData?['phone'] ?? '';
          // Load profile image URL if available
          _profileImageUrl = userData?['profilePicture'] ?? userData?['avatar'];
        });
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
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
        // Auto-upload after selection
        await _saveProfilePicture();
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

  Future<bool> _uploadProfilePicture() async {
    if (_selectedImage == null) return false;

    // Ensure we have a valid name
    final userName = (_nameController.text.trim().isNotEmpty)
        ? _nameController.text.trim()
        : _userData?['name']?.toString().trim();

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
      return false;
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

    // Store original values for rollback
    final originalUserData = Map<String, dynamic>.from(_userData ?? {});
    final originalImageUrl = _profileImageUrl;
    final originalSelectedImage = _selectedImage;

    // OPTIMISTIC UPDATE: Update UI immediately
    if (mounted) {
      setState(() {
        _profileImageUrl = base64DataUrl;
        _userData = {..._userData!, 'profilePicture': base64DataUrl};
        _selectedImage = null; // Clear selected image
      });
    }

    // Invalidate and update cache optimistically
    final cacheService = CacheService();
    await cacheService.deleteCache('cache_user_data');
    await cacheService.cacheUserData(_userData!);

    try {
      final dioClient = DioClient();
      final response = await dioClient.dio.patch(
        '/users/profile/me',
        data: {
          'name': userName,
          'phone': (_phoneController.text.trim().isNotEmpty)
              ? _phoneController.text.trim()
              : _userData?['phone']?.toString().trim(),
          'profilePicture': base64DataUrl,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Success: Reload user data from server
        await _loadUserData();
        return true;
      }

      throw Exception('Upload failed');
    } catch (e) {
      debugPrint('Error uploading profile picture: $e');

      // ROLLBACK: Revert optimistic update on error
      if (mounted) {
        setState(() {
          _userData = originalUserData;
          _profileImageUrl = originalImageUrl;
          _selectedImage = originalSelectedImage;
        });
      }

      // Restore original cache
      await cacheService.deleteCache('cache_user_data');
      if (originalUserData.isNotEmpty) {
        await cacheService.cacheUserData(originalUserData);
      }

      if (mounted) {
        ErrorHandler.showSavingError(context);
      }

      return false;
    }
  }

  Future<void> _saveField(String fieldName) async {
    if (fieldName == 'name' && _nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Provider.of<LanguageProvider>(
              context,
              listen: false,
            ).translate('name_required'),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final body = <String, dynamic>{};
      if (fieldName == 'name') {
        body['name'] = _nameController.text.trim();
        // Keep existing phone if not editing it
        body['phone'] = _phoneController.text.trim();
      } else if (fieldName == 'phone') {
        body['phone'] = _phoneController.text.trim();
        // Keep existing name if not editing it
        body['name'] = _nameController.text.trim();
      }

      final response = await ApiService().put('/users/profile', body: body);

      if (response['success']) {
        // Reload user data
        await _loadUserData();

        if (mounted) {
          setState(() {
            _editingField = null;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                Provider.of<LanguageProvider>(
                  context,
                  listen: false,
                ).translate('settings_saved'),
              ),
              backgroundColor: const Color(0xFF125777),
            ),
          );
        }
      } else {
        // Show specific error message from API
        if (mounted) {
          ErrorHandler.showApiError(context, response);
        }
        return;
      }
    } catch (e) {
      debugPrint('Error saving user data: $e');
      if (mounted) {
        ErrorHandler.showNetworkError(context);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfilePicture() async {
    if (_selectedImage == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final uploadSuccess = await _uploadProfilePicture();
      if (uploadSuccess) {
        await _loadUserData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                Provider.of<LanguageProvider>(
                  context,
                  listen: false,
                ).translate('settings_saved'),
              ),
              backgroundColor: const Color(0xFF125777),
            ),
          );
        }
      } else {
        if (mounted) {
          ErrorHandler.showSavingError(context);
        }
        return;
      }
    } catch (e) {
      debugPrint('Error uploading profile picture: $e');
      if (mounted) {
        ErrorHandler.showNetworkError(context);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0D1B2A)
            : const Color(0xFFF5F5F5),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            languageProvider.translate('user_details'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          backgroundColor: isDark
              ? const Color(0xFF1B263B)
              : const Color(0xFF125777),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final userName = _userData?['name'] ?? 'User';
    final userEmail = _userData?['email'] ?? 'user@example.com';
    final userPhone = _userData?['phone'] ?? 'N/A';
    final createdAt = _userData?['createdAt'] ?? '';

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF5F5F5),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_editingField != null) {
              setState(() {
                // Reset controllers to original values
                _nameController.text = _userData?['name'] ?? '';
                _phoneController.text = _userData?['phone'] ?? '';
                _editingField = null;
                _selectedImage = null;
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          languageProvider.translate('user_details'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDark
            ? const Color(0xFF1B263B)
            : const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Picture
            Center(
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B263B) : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF125777),
                          width: 3,
                        ),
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
                                imageUrl: _profileImageUrl,
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                                placeholder: Icon(
                                  Icons.person,
                                  size: 80,
                                  color: Colors.grey[400],
                                ),
                                errorWidget: Icon(
                                  Icons.person,
                                  size: 80,
                                  color: Colors.grey[400],
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF125777),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF0D1B2A)
                                : const Color(0xFFF5F5F5),
                            width: 3,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // User Information Fields
            _buildEditableInfoCard(
              isDark: isDark,
              languageProvider: languageProvider,
              icon: Icons.person_outline,
              label: languageProvider.translate('full_name'),
              value: userName,
              controller: _nameController,
              fieldName: 'name',
              isEditing: _editingField == 'name',
              onEdit: () {
                setState(() {
                  _editingField = 'name';
                });
              },
              onSave: () => _saveField('name'),
              onCancel: () {
                setState(() {
                  _nameController.text = _userData?['name'] ?? '';
                  _editingField = null;
                });
              },
            ),
            const SizedBox(height: 12),

            _buildInfoCard(
              isDark: isDark,
              languageProvider: languageProvider,
              icon: Icons.email_outlined,
              label: languageProvider.translate('email'),
              value: userEmail,
            ),
            const SizedBox(height: 12),

            _buildEditableInfoCard(
              isDark: isDark,
              languageProvider: languageProvider,
              icon: Icons.phone_outlined,
              label: languageProvider.translate('phone'),
              value: userPhone,
              controller: _phoneController,
              fieldName: 'phone',
              isEditing: _editingField == 'phone',
              keyboardType: TextInputType.phone,
              onEdit: () {
                setState(() {
                  _editingField = 'phone';
                });
              },
              onSave: () => _saveField('phone'),
              onCancel: () {
                setState(() {
                  _phoneController.text = _userData?['phone'] ?? '';
                  _editingField = null;
                });
              },
            ),
            const SizedBox(height: 12),

            if (createdAt.isNotEmpty)
              _buildInfoCard(
                isDark: isDark,
                languageProvider: languageProvider,
                icon: Icons.church_outlined,
                label: languageProvider.translate('member_since'),
                value: _formatDate(createdAt),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required bool isDark,
    required LanguageProvider languageProvider,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B263B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF125777).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF125777), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableInfoCard({
    required bool isDark,
    required LanguageProvider languageProvider,
    required IconData icon,
    required String label,
    required String value,
    required TextEditingController controller,
    required String fieldName,
    required bool isEditing,
    required VoidCallback onEdit,
    required VoidCallback onSave,
    required VoidCallback onCancel,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B263B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF125777).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF125777), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                isEditing
                    ? TextField(
                        controller: controller,
                        keyboardType: keyboardType,
                        autofocus: true,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          hintStyle: TextStyle(
                            color: isDark ? Colors.grey[600] : Colors.grey[400],
                          ),
                        ),
                      )
                    : Text(
                        value,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isEditing)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check, color: Color(0xFF125777)),
                  onPressed: onSave,
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: onCancel,
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            )
          else
            IconButton(
              icon: const Icon(Icons.edit, color: Color(0xFF125777)),
              onPressed: onEdit,
              iconSize: 18,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}
