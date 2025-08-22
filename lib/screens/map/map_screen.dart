import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import '../../services/auth_service.dart';
import '../../services/venue_service.dart';
import '../../models/venue.dart';
import '../../models/team.dart';
import '../../widgets/venue_detail_sheet.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  Set<Marker> _markers = {};
  Set<Circle> _heatCircles = {};
  List<Venue> _venues = [];
  List<Team> _favoriteTeams = [];
  Team? _selectedTeam;
  String _timeFilter = 'now'; // now, tonight, tomorrow
  bool _isLoading = false;
  late VenueService _venueService;
  Timer? _refreshTimer;
  final Map<String, BitmapDescriptor> _markerIcons = {};
  
  // Animation controllers
  late AnimationController _filterAnimationController;
  late Animation<double> _filterAnimation;
  
  // Search
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    final authService = context.read<AuthService>();
    _venueService = VenueService(authService);
    
    _filterAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _filterAnimation = CurvedAnimation(
      parent: _filterAnimationController,
      curve: Curves.easeOutCubic,
    );
    _filterAnimationController.forward();
    
    _initializeMap();
    _loadFavoriteTeams();
    _startRefreshTimer();
  }
  
  @override
  void dispose() {
    _mapController?.dispose();
    _filterAnimationController.dispose();
    _searchController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }
  
  void _startRefreshTimer() {
    // Refresh venue data every 30 seconds for live updates
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_currentPosition != null) {
        _loadVenues();
      }
    });
  }
  
  Future<void> _loadFavoriteTeams() async {
    final prefs = await SharedPreferences.getInstance();
    final teamIds = prefs.getStringList('favoriteTeams') ?? [];
    
    // For now, we'll use mock team data. In production, this would come from Firestore
    setState(() {
      _favoriteTeams = teamIds.map((id) => Team.fromId(id)).toList();
    });
  }
  
  Future<void> _initializeMap() async {
    await _getCurrentLocation();
    await _createCustomMarkers();
    if (_currentPosition != null) {
      await _loadVenues();
    }
  }
  
  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);
    
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }
      
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied');
      }
      
      final position = await Geolocator.getCurrentPosition();
      
      setState(() {
        _currentPosition = position;
      });
      
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          14,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location error: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      
      // Fall back to a default location (NYC)
      setState(() {
        _currentPosition = Position(
          latitude: 40.7580,
          longitude: -73.9855,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _createCustomMarkers() async {
    // Create custom marker icons for different team colors
    for (final team in _favoriteTeams) {
      final icon = await _createTeamMarker(team.primaryColor);
      _markerIcons[team.id] = icon;
    }
    
    // Create a default marker
    _markerIcons['default'] = await _createTeamMarker(Colors.blue);
  }
  
  Future<BitmapDescriptor> _createTeamMarker(Color color) async {
    final pictureRecorder = ui.PictureRecorder();
    final canvas = Canvas(pictureRecorder);
    final paint = Paint()..color = color;
    final shadowPaint = Paint()
      ..color = Colors.black.withAlpha(50)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    
    // Draw shadow
    canvas.drawCircle(const Offset(24, 27), 20, shadowPaint);
    
    // Draw pin shape
    final path = Path()
      ..moveTo(24, 4)
      ..cubicTo(13, 4, 4, 13, 4, 24)
      ..cubicTo(4, 29, 6, 33, 9, 36)
      ..lineTo(24, 52)
      ..lineTo(39, 36)
      ..cubicTo(42, 33, 44, 29, 44, 24)
      ..cubicTo(44, 13, 35, 4, 24, 4)
      ..close();
    
    canvas.drawPath(path, paint);
    
    // Draw inner circle
    final innerPaint = Paint()..color = Colors.white;
    canvas.drawCircle(const Offset(24, 24), 8, innerPaint);
    
    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(48, 56);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    
    return BitmapDescriptor.bytes(bytes!.buffer.asUint8List());
  }
  
  Future<void> _loadVenues() async {
    if (_currentPosition == null) return;
    
    try {
      final venues = await _venueService.getNearbyVenues(
        lat: _currentPosition!.latitude,
        lng: _currentPosition!.longitude,
        radiusKm: 16, // 10 miles
        teamId: _selectedTeam?.id,
        timeFilter: _timeFilter,
      );
      
      setState(() {
        _venues = venues;
        _updateMarkers();
        _updateHeatCircles();
      });
    } catch (e) {
      // Error handled silently in production
    }
  }
  
  void _updateMarkers() {
    final markers = <Marker>{};
    
    for (final venue in _venues) {
      final hasTeamFans = venue.currentFansByTeam.isNotEmpty;
      final dominantTeam = hasTeamFans 
        ? venue.currentFansByTeam.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key
        : null;
      
      final icon = dominantTeam != null && _markerIcons.containsKey(dominantTeam)
        ? _markerIcons[dominantTeam]!
        : _markerIcons['default']!;
      
      markers.add(
        Marker(
          markerId: MarkerId(venue.id),
          position: LatLng(venue.latitude, venue.longitude),
          icon: icon,
          infoWindow: InfoWindow(
            title: venue.name,
            snippet: '${venue.totalCurrentFans} fans here now',
          ),
          onTap: () => _showVenueDetails(venue),
        ),
      );
    }
    
    setState(() {
      _markers = markers;
    });
  }
  
  void _updateHeatCircles() {
    final circles = <Circle>{};
    
    for (final venue in _venues.where((v) => v.totalCurrentFans > 10)) {
      final intensity = math.min(venue.totalCurrentFans / 50, 1.0);
      
      circles.add(
        Circle(
          circleId: CircleId('heat_${venue.id}'),
          center: LatLng(venue.latitude, venue.longitude),
          radius: 100 + (intensity * 200),
          fillColor: Colors.orange.withValues(alpha: intensity * 0.235),
          strokeWidth: 0,
        ),
      );
    }
    
    setState(() {
      _heatCircles = circles;
    });
  }
  
  void _showVenueDetails(Venue venue) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VenueDetailSheet(
        venue: venue,
        venueService: _venueService,
      ),
    );
  }
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _currentPosition != null
                ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                : const LatLng(40.7580, -73.9855), // Default to NYC
              zoom: 14,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              // Map styling can be set here if needed
            },
            markers: _markers,
            circles: _heatCircles,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),
          
          // Top gradient overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          
          // Search bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: _buildSearchBar(),
          ),
          
          // Filter chips
          Positioned(
            top: MediaQuery.of(context).padding.top + 80,
            left: 16,
            right: 16,
            child: _buildFilterChips(),
          ),
          
          // My location button
          Positioned(
            bottom: 100,
            right: 16,
            child: _buildLocationButton(),
          ),
          
          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.4),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildSearchBar() {
    return AnimatedBuilder(
      animation: _filterAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, -50 * (1 - _filterAnimation.value)),
          child: Opacity(
            opacity: _filterAnimation.value,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search venues or locations...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                ),
                onSubmitted: (query) {
                  // Search implementation pending
                },
              ),
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildFilterChips() {
    return AnimatedBuilder(
      animation: _filterAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, -30 * (1 - _filterAnimation.value)),
          child: Opacity(
            opacity: _filterAnimation.value,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Team filters
                  ..._favoriteTeams.map((team) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(team.abbr),
                      selected: _selectedTeam?.id == team.id,
                      onSelected: (selected) {
                        setState(() {
                          _selectedTeam = selected ? team : null;
                        });
                        _loadVenues();
                      },
                      selectedColor: team.primaryColor.withValues(alpha: 0.4),
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: _selectedTeam?.id == team.id
                          ? Colors.white
                          : Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )),
                  
                  const SizedBox(width: 16),
                  
                  // Time filters
                  ...[
                    ('now', 'Now'),
                    ('tonight', 'Tonight'),
                    ('tomorrow', 'Tomorrow'),
                  ].map((filter) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter.$2),
                      selected: _timeFilter == filter.$1,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _timeFilter = filter.$1);
                          _loadVenues();
                        }
                      },
                      selectedColor: Theme.of(context).primaryColor,
                      labelStyle: TextStyle(
                        color: _timeFilter == filter.$1
                          ? Colors.white
                          : Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildLocationButton() {
    return FloatingActionButton(
      onPressed: _getCurrentLocation,
      backgroundColor: Colors.white,
      child: Icon(
        Icons.my_location,
        color: Theme.of(context).primaryColor,
      ),
    );
  }
}
