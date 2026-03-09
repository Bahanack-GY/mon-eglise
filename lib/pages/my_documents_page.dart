import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_service.dart';
import '../services/dio_client.dart';
import '../utils/error_handler.dart';

class MyDocumentsPage extends StatefulWidget {
  const MyDocumentsPage({super.key});

  @override
  State<MyDocumentsPage> createState() => _MyDocumentsPageState();
}

class _MyDocumentsPageState extends State<MyDocumentsPage> {
  bool _isLoading = true;
  List<dynamic> _documents = [];

  // State variables

  @override
  void initState() {
    super.initState();
    _fetchDocuments();
  }

  Future<void> _fetchDocuments() async {
    try {
      final user = await ApiService().getSavedUserData();
      if (user == null || user['id'] == null) {
        setState(() => _isLoading = false);
        return;
      }

      final response = await ApiService().get(
        '/documents/member/${user['id']}',
      );

      if (mounted) {
        setState(() {
          _documents = (response as List).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching documents: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showUploadModal() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const UploadDocumentModal(),
    ).then((uploaded) {
      if (uploaded == true) {
        _fetchDocuments();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(
          languageProvider.translate('my_documents'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDark
            ? const Color(0xFF1B263B)
            : const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showUploadModal,
        backgroundColor: const Color(0xFF125777),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _documents.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_open, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    languageProvider.translate('no_results_found'),
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _documents.length,
              itemBuilder: (context, index) {
                final doc = _documents[index];
                return Card(
                  color: isDark ? const Color(0xFF1B263B) : Colors.white,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF125777).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.description,
                        color: Color(0xFF125777),
                      ),
                    ),
                    title: Text(
                      doc['title'] ?? 'Untitled',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      languageProvider.translate(
                        (doc['type'] ?? '').toString().toLowerCase(),
                      ),
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    trailing: doc['isVerified'] == true
                        ? const Icon(Icons.verified, color: Colors.blue)
                        : null,
                  ),
                );
              },
            ),
    );
  }
}

class UploadDocumentModal extends StatefulWidget {
  const UploadDocumentModal({super.key});

  @override
  State<UploadDocumentModal> createState() => _UploadDocumentModalState();
}

class _UploadDocumentModalState extends State<UploadDocumentModal> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();

  String? _selectedType;
  Map<String, dynamic>? _selectedChurch;
  List<dynamic> _subscribedChurches = [];

  PlatformFile? _selectedFile;
  File? _selectedImage;
  bool _isUploading = false;

  final List<String> _documentTypes = [
    'BAPTISM_CERTIFICATE',
    'MARRIAGE_CERTIFICATE',
    'DEDICATION_CERTIFICATE',
    'MEMBERSHIP_CERTIFICATE',
    'CONFIRMATION_CERTIFICATE',
    'ORDINATION_CERTIFICATE',
    'BIRTH_CERTIFICATE',
    'DEATH_CERTIFICATE',
    'OTHER',
  ];

  @override
  void initState() {
    super.initState();
    _loadChurches();
  }

  Future<void> _loadChurches() async {
    try {
      final response = await ApiService().get('/subscriptions/my-favorites');
      if (response['success'] == true) {
        setState(() {
          _subscribedChurches = (response['data'] as List)
              .map((sub) => sub['church'])
              .toList();
          if (_subscribedChurches.isNotEmpty) {
            _selectedChurch = _subscribedChurches.first;
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading churches: $e');
    }
  }

  Future<void> _pickFile() async {
    // Show dialog to choose between File Picker and Image Picker
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: const Text('Document (PDF, etc.)'),
              onTap: () => Navigator.pop(context, 'file'),
            ),
          ],
        ),
      ),
    );

    if (choice == 'file') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (result != null) {
        setState(() {
          _selectedFile = result.files.first;
          _selectedImage = null;
        });
      }
    } else if (choice == 'camera' || choice == 'gallery') {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      );
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _selectedFile = null;
        });
      }
    }
  }

  Future<void> _upload() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFile == null && _selectedImage == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a file')));
      return;
    }
    if (_selectedChurch == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a church')));
      return;
    }

    setState(() => _isUploading = true);

    try {
      final user = await ApiService().getSavedUserData();
      final String filePath = _selectedImage?.path ?? _selectedFile!.path!;
      final String fileName = _selectedImage != null
          ? filePath.split('/').last
          : _selectedFile!.name;

      FormData formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
        'churchId': _selectedChurch!['id'],
        'memberId': user!['id'],
        'type': _selectedType,
        'title': _titleController.text,
      });

      final dio = DioClient().dio;
      await dio.post('/documents', data: formData);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              Provider.of<LanguageProvider>(
                context,
                listen: false,
              ).translate('upload_success'),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Upload failed: $e');
      if (mounted) {
        ErrorHandler.showNetworkError(context);
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Container(
      padding: EdgeInsets.only(
        top: 16,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              languageProvider.translate('upload_document'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('document_title'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) => v?.isEmpty == true
                  ? languageProvider.translate('field_required')
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: InputDecoration(
                labelText: languageProvider.translate('document_type'),
                border: const OutlineInputBorder(),
              ),
              items: _documentTypes.map((t) {
                return DropdownMenuItem(
                  value: t,
                  child: Text(languageProvider.translate(t.toLowerCase())),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedType = v),
              validator: (v) => v == null
                  ? languageProvider.translate('field_required')
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedChurch?['id']
                  ?.toString(), // Use ID as value to ensure equality check works
              decoration: InputDecoration(
                labelText: languageProvider.translate('my_church'),
                border: const OutlineInputBorder(),
              ),
              items: _subscribedChurches.map<DropdownMenuItem<String>>((c) {
                return DropdownMenuItem<String>(
                  value: c['id'].toString(), // Ensure ID is string
                  child: Text(c['name'] ?? 'Unknown'),
                );
              }).toList(),
              onChanged: (v) {
                setState(() {
                  _selectedChurch = _subscribedChurches.firstWhere(
                    (c) => c['id'].toString() == v,
                  );
                });
              },
              validator: (v) => v == null
                  ? languageProvider.translate('field_required')
                  : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickFile,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedFile != null || _selectedImage != null
                          ? Icons.check_circle
                          : Icons.upload_file,
                      color: _selectedFile != null || _selectedImage != null
                          ? Colors.green
                          : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedFile != null
                            ? _selectedFile!.name
                            : _selectedImage != null
                            ? _selectedImage!.path.split('/').last
                            : languageProvider.translate(
                                'select_file_instruction',
                              ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isUploading ? null : _upload,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF125777),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isUploading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      languageProvider.translate('save'),
                      style: const TextStyle(fontSize: 16, color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
