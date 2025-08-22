import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  State<LocationPermissionScreen> createState() => _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  bool _isRequestingPermission = false;

  @override
  void initState() {
    super.initState();
    _checkCurrentPermission();
  }

  Future<void> _checkCurrentPermission() async {
    final status = await Permission.location.status;
    
    // If already granted, auto-continue
    if (status.isGranted) {
      await _completeOnboarding();
    }
  }

  Future<void> _requestLocationPermission() async {
    setState(() {
      _isRequestingPermission = true;
    });

    try {
      // Request permission
      final status = await Permission.locationWhenInUse.request();

      if (status.isGranted) {
        // Get current location to cache it
        try {
          final position = await Geolocator.getCurrentPosition();
          
          // Save location to preferences
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble('lastLat', position.latitude);
          await prefs.setDouble('lastLng', position.longitude);
        } catch (e) {
          // Location service might be disabled, but permission is granted
        }
        
        await _completeOnboarding();
      } else if (status.isPermanentlyDenied) {
        // Show dialog to open settings
        if (mounted) {
          _showSettingsDialog();
        }
      }
    } finally {
      setState(() {
        _isRequestingPermission = false;
      });
    }
  }

  Future<void> _skipLocationPermission() async {
    // Mark onboarding as complete even without location
    await _completeOnboarding();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboardingComplete', true);
    
    if (mounted) {
      // Navigate to main app
      context.go('/home');
    }
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'FLY needs location access to show you nearby venues and fans. '
          'Please enable location permission in your device settings.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _skipLocationPermission();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Location icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on,
                  size: 60,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate()
                .fadeIn(duration: 600.ms)
                .scale(delay: 200.ms, duration: 400.ms),
              
              const SizedBox(height: 40),
              
              // Title
              const Text(
                'Enable Location',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ).animate()
                .fadeIn(delay: 400.ms, duration: 600.ms)
                .slideY(begin: 0.5, end: 0),
              
              const SizedBox(height: 16),
              
              // Description
              Text(
                'FLY uses your location to show you\nnearby venues and fellow fans',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
              ).animate()
                .fadeIn(delay: 600.ms, duration: 600.ms)
                .slideY(begin: 0.5, end: 0),
              
              const SizedBox(height: 60),
              
              // Benefits list
              _buildBenefitItem(
                icon: Icons.map,
                title: 'Find Nearby Venues',
                description: 'Discover sports bars and watch parties in your area',
                delay: 800,
              ),
              
              const SizedBox(height: 20),
              
              _buildBenefitItem(
                icon: Icons.people,
                title: 'Connect with Fans',
                description: 'See where fellow supporters are gathering',
                delay: 900,
              ),
              
              const SizedBox(height: 20),
              
              _buildBenefitItem(
                icon: Icons.directions,
                title: 'Get Directions',
                description: 'Navigate to the best spots to watch the game',
                delay: 1000,
              ),
              
              const Spacer(),
              
              // Buttons
              Column(
                children: [
                  // Enable Location button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isRequestingPermission 
                          ? null 
                          : _requestLocationPermission,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isRequestingPermission
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Enable Location',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ).animate()
                    .fadeIn(delay: 1200.ms, duration: 600.ms)
                    .slideY(begin: 1, end: 0),
                  
                  const SizedBox(height: 12),
                  
                  // Skip button
                  TextButton(
                    onPressed: _skipLocationPermission,
                    child: Text(
                      'Maybe Later',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ).animate()
                    .fadeIn(delay: 1400.ms, duration: 600.ms),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitItem({
    required IconData icon,
    required String title,
    required String description,
    required int delay,
  }) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).primaryColor,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate()
      .fadeIn(delay: delay.ms, duration: 600.ms)
      .slideX(begin: -0.5, end: 0);
  }
}
