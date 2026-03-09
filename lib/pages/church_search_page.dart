import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import '../config/routes.dart';
import '../utils/error_handler.dart';

/// Church Search Page
/// Shows nearby churches on a map with search functionality
class ChurchSearchPage extends StatefulWidget {
  const ChurchSearchPage({super.key});

  @override
  State<ChurchSearchPage> createState() => _ChurchSearchPageState();
}

class _ChurchSearchPageState extends State<ChurchSearchPage> {
  final _searchController = TextEditingController();
  // final _searchBarKey = GlobalKey(); // Key for tutorial
  final Set<String> _selectedChurchIds = {};
  bool _isLoading = true;
  bool _isSubscribing = false;
  bool _showMapView = false; // Default to list view
  Timer? _debounceTimer;
  String _selectedFilter = 'ALL'; // ALL, CHURCH, PRAYER_GROUP
  String? _selectedCategoryId; // null = all categories

  // Church data from API
  List<Map<String, dynamic>> _churches = [];
  List<Map<String, dynamic>> _filteredChurches = [];
  List<Map<String, dynamic>> _categories = []; // Available categories from API
  Set<String> _followedChurchIds = {}; // Track churches user already follows
  String? _errorMessage;

  // Google Maps
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  Position? _currentPosition;
  BitmapDescriptor? _churchMarkerIcon;
  BitmapDescriptor? _churchSelectedMarkerIcon;
  BitmapDescriptor? _prayerGroupMarkerIcon;
  BitmapDescriptor? _prayerGroupSelectedMarkerIcon;
  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(3.8667, 11.5167), // Yaoundé, Cameroon
    zoom: 12,
  );

  @override
  void initState() {
    super.initState();
    _loadCustomMarkers();
    _loadFollowedChurches();
    _loadCategories();
    _fetchChurches();

    // Trigger tutorial
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _showTutorial();
    // });
  }

  // void _showTutorial() {
  //   final languageProvider = Provider.of<LanguageProvider>(
  //     context,
  //     listen: false,
  //   );
  //   TutorialService().showChurchSearchTour(
  //     context: context,
  //     searchBarKey: _searchBarKey,
  //     languageProvider: languageProvider,
  //   );
  // }

  /// Load available church categories from API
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

  /// Load custom marker icons
  Future<void> _loadCustomMarkers() async {
    try {
      // Create markers based on icons
      _churchMarkerIcon = await _createIconMarker(
        Icons.church,
        const Color(0xFF125777), // Primary color
        Colors.white,
      );

      _churchSelectedMarkerIcon = await _createIconMarker(
        Icons.church,
        const Color(0xFF3bbec7), // Accent color
        Colors.white,
      );

      _prayerGroupMarkerIcon = await _createIconMarker(
        Icons.volunteer_activism,
        const Color(0xFFE65100), // Orange for prayer groups
        Colors.white,
      );

      _prayerGroupSelectedMarkerIcon = await _createIconMarker(
        Icons.volunteer_activism,
        Colors.orangeAccent,
        Colors.white,
      );
    } catch (e) {
      debugPrint('Error loading custom markers: $e');
    }
  }

  /// Create a custom marker from an IconData
  Future<BitmapDescriptor> _createIconMarker(
    IconData iconData,
    Color backgroundColor,
    Color iconColor,
  ) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const double size = 100.0; // Marker size
    final Paint paint = Paint()..isAntiAlias = true;

    // Draw shadow
    paint.color = Colors.black.withOpacity(0.3);
    canvas.drawCircle(
      const Offset(size / 2, size / 2 + 4),
      size / 2 - 2,
      paint,
    );

    // Draw background circle
    paint.color = backgroundColor;
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2 - 4, paint);

    // Draw icon
    TextPainter textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = TextSpan(
      text: String.fromCharCode(iconData.codePoint),
      style: TextStyle(
        fontSize: size * 0.6,
        fontFamily: iconData.fontFamily,
        color: iconColor,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
    );

    final ui.Image image = await pictureRecorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final ByteData? byteData = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    final Uint8List bytes = byteData!.buffer.asUint8List();

    return BitmapDescriptor.fromBytes(bytes);
  }

  /// Fetch churches from API with optional filters
  Future<void> _fetchChurches({String? searchQuery}) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Build query parameters
      Map<String, String>? filters;
      if (searchQuery != null && searchQuery.isNotEmpty) {
        filters = {'name': searchQuery};
      }

      final response = await ApiService().getChurches(filters: filters);

      if (!mounted) return;
      print('🔍 API Response: $response');

      if (response['success']) {
        // response['data'] contains the paginated response: {data: [], total, page, ...}
        final paginatedData = response['data'];
        print('📊 Paginated Data: $paginatedData');
        print('📊 Paginated Data Type: ${paginatedData.runtimeType}');

        // Extract the actual array of churches from the 'data' field
        final churchList =
            (paginatedData is Map && paginatedData['data'] is List)
            ? paginatedData['data'] as List
            : [];

        print('⛪ Church List Length: ${churchList.length}');

        final churches = churchList.map((church) {
          // Parse latitude and longitude safely - handle String, int, double, num
          double lat = 3.8667; // Default to Yaoundé coordinates
          double lng = 11.5167;

          try {
            if (church['latitude'] != null) {
              if (church['latitude'] is num) {
                lat = (church['latitude'] as num).toDouble();
              } else {
                lat = double.tryParse(church['latitude'].toString()) ?? 3.8667;
              }
            }
            if (church['longitude'] != null) {
              if (church['longitude'] is num) {
                lng = (church['longitude'] as num).toDouble();
              } else {
                lng =
                    double.tryParse(church['longitude'].toString()) ?? 11.5167;
              }
            }
          } catch (e) {
            print('⚠️  Error parsing coordinates for ${church['name']}: $e');
            // Keep default coordinates
          }

          return {
            'id': church['id'].toString(),
            'name': church['name']?.toString() ?? '',
            'location': church['location']?.toString() ?? '',
            'address': church['address']?.toString() ?? '',
            'type': church['type']?.toString() ?? 'CHURCH',
            'categoryId': church['category']?['id']?.toString() ?? church['categoryId']?.toString(),
            'categoryName': church['category']?['name']?.toString(),
            'members': church['membersCount'] ?? 0,
            'distance': '0 km', // Calculate if location data available
            'lat': lat,
            'lng': lng,
          };
        }).toList();

        if (!mounted) return;

        setState(() {
          _churches = churches;
          _applyFilters(); // Apply filters initially
          _isLoading = false;
        });

        // Create markers after churches are loaded
        _createMarkers();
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
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
      print('⚠️  Error fetching churches: $e');
      ErrorHandler.showLoadingError(context);
    }
  }

  /// Apply filters based on selection and search
  void _applyFilters() {
    if (!mounted) return;

    setState(() {
      _filteredChurches = _churches.where((church) {
        // Filter by type
        if (_selectedFilter != 'ALL') {
          if (church['type'] != _selectedFilter) return false;
        }
        // Filter by category
        if (_selectedCategoryId != null) {
          if (church['categoryId'] != _selectedCategoryId) return false;
        }
        return true;
      }).toList();
    });
  }

  /// Subscribe to multiple churches
  Future<void> _subscribeToChurches() async {
    if (_selectedChurchIds.isEmpty) {
      final languageProvider = Provider.of<LanguageProvider>(
        context,
        listen: false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(languageProvider.translate('no_churches_found')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      _isSubscribing = true;
    });

    try {
      int successCount = 0;

      for (final churchId in _selectedChurchIds) {
        final response = await ApiService().subscribeToChurch(
          churchId,
          notificationsEnabled: true,
        );

        if (response['success']) {
          successCount++;
        }
      }

      if (mounted) {
        if (successCount > 0) {
          // Navigate to main app after successful subscription
          Navigator.pushReplacementNamed(context, AppRoutes.home);
        } else {
          setState(() {
            _isSubscribing = false;
          });

          // Show specific error message
          ErrorHandler.showSavingError(context);
        }
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSubscribing = false;
      });

      debugPrint('Error subscribing to churches: $e');

      if (mounted) {
        ErrorHandler.showNetworkError(context);
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  /// Get current user location
  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          final languageProvider = Provider.of<LanguageProvider>(
            context,
            listen: false,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                languageProvider.translate('location_permission_denied') ??
                    'Location permission is required to find nearby churches. Please enable it in settings.',
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
      });

      // Animate camera to user location
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          14,
        ),
      );

      // Update distances to churches
      _updateDistances(position);
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageProvider.translate('location_error') ??
                  'Unable to get your location. Please check your GPS settings.',
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  /// Update distances to all churches based on user position
  void _updateDistances(Position userPosition) {
    if (!mounted) return;

    setState(() {
      for (var church in _churches) {
        final double distance =
            Geolocator.distanceBetween(
              userPosition.latitude,
              userPosition.longitude,
              church['lat'],
              church['lng'],
            ) /
            1000; // Convert to km

        church['distance'] = '${distance.toStringAsFixed(1)} km';
      }

      // Sort by distance
      _churches.sort((a, b) {
        final distA =
            double.tryParse(a['distance'].toString().split(' ')[0]) ?? 999;
        final distB =
            double.tryParse(b['distance'].toString().split(' ')[0]) ?? 999;
        return distA.compareTo(distB);
      });

      _applyFilters();
    });

    // Recreate markers with updated distances
    _createMarkers();
  }

  /// Create markers for all churches
  void _createMarkers() {
    if (!mounted) return;

    setState(() {
      _markers.clear();

      for (var church in _filteredChurches) {
        final isSelected = _selectedChurchIds.contains(church['id']);

        // Use custom marker icons if loaded, otherwise use default
        final isPrayerGroup = church['type'] == 'PRAYER_GROUP';

        // Use custom marker icons if loaded, otherwise use default
        BitmapDescriptor markerIcon;
        if (_churchMarkerIcon != null) {
          if (isPrayerGroup) {
            markerIcon = isSelected
                ? (_prayerGroupSelectedMarkerIcon ??
                      BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueOrange,
                      ))
                : (_prayerGroupMarkerIcon ??
                      BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueYellow,
                      ));
          } else {
            markerIcon = isSelected
                ? (_churchSelectedMarkerIcon ??
                      BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueCyan,
                      ))
                : (_churchMarkerIcon ??
                      BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueBlue,
                      ));
          }
        } else {
          markerIcon = BitmapDescriptor.defaultMarkerWithHue(
            isSelected ? BitmapDescriptor.hueBlue : BitmapDescriptor.hueRed,
          );
        }

        _markers.add(
          Marker(
            markerId: MarkerId(church['id']),
            position: LatLng(church['lat'], church['lng']),
            icon: markerIcon,
            infoWindow: InfoWindow(
              title: church['name'],
              snippet: '${church['location']} • ${church['distance']}',
            ),
            onTap: () {
              // Show modal instead of just selecting
              _showChurchDetailsModal(church);
            },
          ),
        );
      }
    });
  }

  /// Zoom in map
  void _zoomIn() {
    _mapController?.animateCamera(CameraUpdate.zoomIn());
  }

  /// Zoom out map
  void _zoomOut() {
    _mapController?.animateCamera(CameraUpdate.zoomOut());
  }

  /// Elastic search with fuzzy matching
  /// Filter churches with debounce - queries backend API
  void _filterChurches(String query) {
    // Cancel previous timer
    _debounceTimer?.cancel();

    // Set a new timer - wait 500ms after user stops typing
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      // Fetch from backend with search query
      _fetchChurches(searchQuery: query.trim());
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
          : const Color(0xFFF5F5F5),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B263B) : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.2 : 0.05,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back Button and Title Row
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            languageProvider.translate('find_your_church'),
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      languageProvider.translate('search_subtitle'),
                      style: TextStyle(
                        fontSize: 15,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Type Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(
                            'ALL',
                            languageProvider.translate('all'),
                            isDark,
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'CHURCH',
                            languageProvider.translate('churches'),
                            isDark,
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'PRAYER_GROUP',
                            languageProvider.translate('prayer_groups'),
                            isDark,
                          ),
                        ],
                      ),
                    ),

                    // Category Filter Chips (shown only when categories are loaded)
                    if (_categories.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildCategoryChip(null, languageProvider.translate('all'), isDark),
                            ..._categories.map(
                              (cat) => Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _buildCategoryChip(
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

                    // Search Bar with Location Button
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            // key: _searchBarKey,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF0D1B2A)
                                  : const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? const Color(
                                        0xFF415A77,
                                      ).withValues(alpha: 0.3)
                                    : Colors.grey.withValues(alpha: 0.2),
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _filterChurches,
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                              decoration: InputDecoration(
                                hintText: languageProvider.translate(
                                  'search_churches',
                                ),
                                hintStyle: TextStyle(
                                  color: isDark
                                      ? Colors.grey[500]
                                      : Colors.grey[500],
                                ),
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: Color(0xFF125777),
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
                                          _filterChurches('');
                                        },
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: Colors.transparent,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF125777),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.my_location,
                              color: Colors.white,
                            ),
                            onPressed: _getCurrentLocation,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Google Map (only shown when _showMapView is true)
            if (_showMapView)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Container(
                  margin: const EdgeInsets.only(top: 8),
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: _initialPosition,
                        markers: _markers,
                        myLocationEnabled: true,
                        myLocationButtonEnabled: false,
                        mapType: MapType.normal,
                        zoomControlsEnabled: false,
                        // Enable all map gestures
                        scrollGesturesEnabled: true,
                        zoomGesturesEnabled: true,
                        tiltGesturesEnabled: true,
                        rotateGesturesEnabled: true,
                        // Allow map to capture gestures inside ScrollView
                        gestureRecognizers:
                            <Factory<OneSequenceGestureRecognizer>>{
                              Factory<PanGestureRecognizer>(
                                () => PanGestureRecognizer(),
                              ),
                              Factory<ScaleGestureRecognizer>(
                                () => ScaleGestureRecognizer(),
                              ),
                              Factory<TapGestureRecognizer>(
                                () => TapGestureRecognizer(),
                              ),
                              Factory<VerticalDragGestureRecognizer>(
                                () => VerticalDragGestureRecognizer(),
                              ),
                            },
                        onMapCreated: (GoogleMapController controller) {
                          _mapController = controller;
                        },
                      ),

                      // Map Controls
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Column(
                          children: [
                            _buildMapControl(Icons.add, _zoomIn, isDark),
                            const SizedBox(height: 8),
                            _buildMapControl(Icons.remove, _zoomOut, isDark),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Church List Header (only show in list view)
            if (!_showMapView)
              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1B263B) : Colors.white,
                    borderRadius: BorderRadius.zero,
                  ),
                  padding: const EdgeInsets.only(
                    top: 8,
                    left: 20,
                    right: 20,
                    bottom: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        languageProvider.translate('nearby_churches'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        '${_filteredChurches.length} ${languageProvider.translate('found')}',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Church Cards or Loading/Error State (only show in list view)
            if (!_showMapView)
              if (_isLoading)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF125777),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          languageProvider.translate('loading_churches'),
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (_errorMessage != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: RefreshIndicator(
                    onRefresh: () => _fetchChurches(),
                    color: const Color(0xFF125777),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: MediaQuery.of(context).size.height * 0.4,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: isDark
                                    ? Colors.grey[600]
                                    : Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                languageProvider.translate('error_try_again'),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _fetchChurches,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF125777),
                                ),
                                child: Text(
                                  languageProvider.translate('retry'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else if (_filteredChurches.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: RefreshIndicator(
                    onRefresh: () => _fetchChurches(),
                    color: const Color(0xFF125777),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: MediaQuery.of(context).size.height * 0.4,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.church_outlined,
                                size: 64,
                                color: isDark
                                    ? Colors.grey[600]
                                    : Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                languageProvider.translate('no_churches_found'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.grey[300]
                                      : Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 8,
                    bottom: (_selectedChurchIds.isNotEmpty && !_isLoading)
                        ? 90
                        : 80, // Extra padding for fixed button + FAB
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final church = _filteredChurches[index];
                      return _buildChurchCard(church, isDark, languageProvider);
                    }, childCount: _filteredChurches.length),
                  ),
                ),
          ],
        ),
      ),
      // Fixed bottom button (only show in list view)
      bottomNavigationBar:
          (!_showMapView && _selectedChurchIds.isNotEmpty && !_isLoading)
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0D1B2A) : Colors.white,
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
                    onPressed: _isSubscribing ? null : _subscribeToChurches,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF125777),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubscribing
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
                        : Text(
                            '${languageProvider.translate('follow')} (${_selectedChurchIds.length})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            )
          : null,
      floatingActionButton: _buildToggleButton(isDark),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildFilterChip(String filterValue, String label, bool isDark) {
    final isSelected = _selectedFilter == filterValue;
    return FilterChip(
      selected: isSelected,
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? Colors.white
              : (isDark ? Colors.white : Colors.black87),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      backgroundColor: isDark ? const Color(0xFF0D1B2A) : Colors.white,
      selectedColor: const Color(0xFF125777),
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
        if (selected) {
          setState(() {
            _selectedFilter = filterValue;
            _applyFilters();
            _createMarkers();
          });
        }
      },
    );
  }

  Widget _buildCategoryChip(String? categoryId, String label, bool isDark) {
    final isSelected = _selectedCategoryId == categoryId;
    return FilterChip(
      selected: isSelected,
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? Colors.white
              : (isDark ? Colors.white : Colors.black87),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      backgroundColor: isDark ? const Color(0xFF0D1B2A) : Colors.white,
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
          _applyFilters();
          _createMarkers();
        });
      },
    );
  }

  Widget _buildToggleButton(bool isDark) {
    return FloatingActionButton(
      onPressed: () {
        setState(() {
          _showMapView = !_showMapView;
        });
      },
      backgroundColor: const Color(0xFF125777),
      child: Icon(_showMapView ? Icons.list : Icons.map, color: Colors.white),
    );
  }

  Widget _buildMapControl(IconData icon, VoidCallback onPressed, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B263B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, color: isDark ? Colors.white : Colors.black87),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildChurchCard(
    Map<String, dynamic> church,
    bool isDark,
    LanguageProvider languageProvider,
  ) {
    final isSelected = _selectedChurchIds.contains(church['id']);
    final isAlreadyFollowed = _followedChurchIds.contains(church['id']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1B2A) : const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isSelected || isAlreadyFollowed)
              ? const Color(0xFF125777)
              : (isDark
                    ? const Color(0xFF415A77).withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.2)),
          width: (isSelected || isAlreadyFollowed) ? 2 : 1,
        ),
        boxShadow: (isSelected || isAlreadyFollowed)
            ? [
                BoxShadow(
                  color: const Color(0xFF125777).withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isAlreadyFollowed
              ? null
              : () {
                  setState(() {
                    if (isSelected) {
                      _selectedChurchIds.remove(church['id']);
                    } else {
                      _selectedChurchIds.add(church['id']);
                    }
                  });
                },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF125777),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    church['type'] == 'PRAYER_GROUP'
                        ? Icons.volunteer_activism
                        : Icons.church,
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
                        church['name'],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: isDark ? Colors.grey[500] : Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              church['location'],
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.people,
                            size: 14,
                            color: isDark ? Colors.grey[500] : Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${church['members']} ${languageProvider.translate('members')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.grey[500]
                                  : Colors.grey[600],
                            ),
                          ),
                          if (church['categoryName'] != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3bbec7).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                church['categoryName'] as String,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF3bbec7),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Show modal with church details and follow button
  void _showChurchDetailsModal(Map<String, dynamic> church) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDark = themeProvider.isDarkMode(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            bool isFollowed = _followedChurchIds.contains(church['id']);
            bool isProcessing = false;

            return Container(
              height: MediaQuery.of(context).size.height * 0.45,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B263B) : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Church Icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFF125777),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF125777).withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      church['type'] == 'PRAYER_GROUP'
                          ? Icons.volunteer_activism
                          : Icons.church,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Church Name
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      church['name'],
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Location
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        church['location'],
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Follow Button
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: isProcessing
                            ? null
                            : () async {
                                setModalState(() {
                                  isProcessing = true;
                                });

                                try {
                                  final apiService = ApiService();
                                  Map<String, dynamic> response;

                                  if (isFollowed) {
                                    // Logic for unfollow if needed, currently assumes follow touches subscription endpoint
                                    response = await apiService
                                        .subscribeToChurch(
                                          church['id'],
                                          notificationsEnabled: true,
                                        );
                                  } else {
                                    response = await apiService
                                        .subscribeToChurch(
                                          church['id'],
                                          notificationsEnabled: true,
                                        );
                                  }

                                  if (response['success']) {
                                    if (mounted) {
                                      setState(() {
                                        if (!isFollowed) {
                                          _followedChurchIds.add(church['id']);
                                          _selectedChurchIds.add(church['id']);
                                        }
                                        _createMarkers();
                                      });
                                    }
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isFollowed
                                              ? 'Updated subscription'
                                              : languageProvider.translate(
                                                  'subscribed_successfully',
                                                ),
                                        ),
                                        backgroundColor: const Color(
                                          0xFF125777,
                                        ),
                                      ),
                                    );
                                  } else {
                                    if (mounted) {
                                      ErrorHandler.showSavingError(context);
                                    }
                                  }
                                } catch (e) {
                                  print('Error subscribing: $e');
                                  if (mounted) {
                                    ErrorHandler.showNetworkError(context);
                                  }
                                } finally {
                                  if (mounted) {
                                    setModalState(() {
                                      isProcessing = false;
                                    });
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFollowed
                              ? (isDark ? Colors.white10 : Colors.grey[200])
                              : const Color(0xFF125777),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: isFollowed ? 0 : 4,
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isFollowed
                                    ? languageProvider.translate('following')
                                    : languageProvider.translate('follow'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isFollowed
                                      ? (isDark
                                            ? Colors.white70
                                            : Colors.black54)
                                      : Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
