import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import '../models/venue.dart';
import '../models/team.dart';
import '../models/event.dart';
import '../services/venue_service.dart';
import '../services/checkin_service.dart';
import 'animated_counter.dart';
import 'upcoming_event_card.dart';

class VenueDetailSheet extends StatefulWidget {
  final Venue venue;
  final VenueService venueService;
  
  const VenueDetailSheet({
    super.key,
    required this.venue,
    required this.venueService,
  });
  
  @override
  State<VenueDetailSheet> createState() => _VenueDetailSheetState();
}

class _VenueDetailSheetState extends State<VenueDetailSheet> with TickerProviderStateMixin {
  late Venue _currentVenue;
  late CheckInService _checkInService;
  Timer? _pollingTimer;
  Timer? _checkInTimer;
  bool _isCheckedIn = false;
  DateTime? _checkInExpiry;
  String _remainingTime = '';
  
  // Animation controllers
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late AnimationController _trendController;
  late Animation<double> _slideAnimation;
  late Animation<double> _pulseAnimation;
  
  // Trending data
  int _previousFanCount = 0;
  bool _isTrendingUp = false;
  bool _isTrendingDown = false;
  
  // Mock upcoming events (will come from Firestore later)
  List<Event> _upcomingEvents = [];
  
  @override
  void initState() {
    super.initState();
    _currentVenue = widget.venue;
    _previousFanCount = widget.venue.totalCurrentFans;
    _checkInService = CheckInService(widget.venueService.authService);
    
    // Setup animations
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _trendController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _slideAnimation = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    );
    
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
    
    _slideController.forward();
    
    // Start polling for live updates
    _startPolling();
    _loadUpcomingEvents();
    _checkExistingCheckIn();
  }
  
  @override
  void dispose() {
    _pollingTimer?.cancel();
    _checkInTimer?.cancel();
    _slideController.dispose();
    _pulseController.dispose();
    _trendController.dispose();
    super.dispose();
  }
  
  void _startPolling() {
    // Poll every 3 seconds for live updates
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final presence = await widget.venueService.getVenuePresence(_currentVenue.id);
        
        if (mounted) {
          setState(() {
            _previousFanCount = _currentVenue.totalCurrentFans;
            
            // Update venue with new presence data
            _currentVenue = Venue(
              id: _currentVenue.id,
              name: _currentVenue.name,
              address: _currentVenue.address,
              latitude: _currentVenue.latitude,
              longitude: _currentVenue.longitude,
              placeId: _currentVenue.placeId,
              isPartner: _currentVenue.isPartner,
              amenities: _currentVenue.amenities,
              photos: _currentVenue.photos,
              currentFansByTeam: presence,
              totalCurrentFans: presence.values.fold(0, (sum, count) => sum + count),
              currentEventId: _currentVenue.currentEventId,
              currentEventTitle: _currentVenue.currentEventTitle,
              distance: _currentVenue.distance,
            );
            
            // Update trending indicators
            if (_currentVenue.totalCurrentFans > _previousFanCount) {
              _isTrendingUp = true;
              _isTrendingDown = false;
              _trendController.forward(from: 0);
            } else if (_currentVenue.totalCurrentFans < _previousFanCount) {
              _isTrendingUp = false;
              _isTrendingDown = true;
              _trendController.forward(from: 0);
            } else {
              _isTrendingUp = false;
              _isTrendingDown = false;
            }
          });
        }
      } catch (e) {
        // Error handled silently
      }
    });
  }
  
  Future<void> _checkExistingCheckIn() async {
    try {
      final checkIn = await _checkInService.getCurrentCheckIn();
      if (checkIn != null && checkIn.venueId == _currentVenue.id) {
        setState(() {
          _isCheckedIn = true;
          _checkInExpiry = checkIn.expiresAt;
        });
        _startCheckInTimer();
      }
    } catch (e) {
      // Error handled silently
    }
  }
  
  Future<void> _loadUpcomingEvents() async {
    // Mock data for now
    setState(() {
      _upcomingEvents = [
        Event(
          id: 'event_1',
          teamId: 'nfl_jets',
          league: 'NFL',
          startTime: DateTime.now().add(const Duration(hours: 3)),
          endTime: DateTime.now().add(const Duration(hours: 6)),
          venueId: _currentVenue.id,
          title: 'Jets vs Patriots',
        ),
        Event(
          id: 'event_2',
          teamId: 'nfl_giants',
          league: 'NFL',
          startTime: DateTime.now().add(const Duration(days: 1, hours: 20)),
          endTime: DateTime.now().add(const Duration(days: 2)),
          venueId: _currentVenue.id,
          title: 'Giants vs Eagles',
        ),
        Event(
          id: 'event_3',
          teamId: 'nba_knicks',
          league: 'NBA',
          startTime: DateTime.now().add(const Duration(days: 3, hours: 19)),
          endTime: DateTime.now().add(const Duration(days: 3, hours: 22)),
          venueId: _currentVenue.id,
          title: 'Knicks vs Celtics',
        ),
      ];
    });
  }
  
  Future<void> _handleCheckIn() async {
    setState(() {
      _isCheckedIn = true;
      _checkInExpiry = DateTime.now().add(const Duration(hours: 3));
    });
    
    // Trigger pulse animation
    _pulseController.forward().then((_) {
      _pulseController.reverse();
    });
    
    // Start the timer
    _startCheckInTimer();
    
    try {
      await _checkInService.checkIn(
        venueId: _currentVenue.id,
        teamId: _currentVenue.dominantTeam,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checked in successfully! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          _isCheckedIn = false;
          _checkInExpiry = null;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Check-in failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Future<void> _handleLeave() async {
    setState(() {
      _isCheckedIn = false;
      _checkInExpiry = null;
      _remainingTime = '';
    });
    
    _checkInTimer?.cancel();
    
    try {
      await _checkInService.checkOut();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have left the venue'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      // Error handled silently
    }
  }
  
  void _startCheckInTimer() {
    _checkInTimer?.cancel();
    
    _checkInTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_checkInExpiry != null) {
        final remaining = _checkInExpiry!.difference(DateTime.now());
        
        if (remaining.isNegative) {
          setState(() {
            _isCheckedIn = false;
            _checkInExpiry = null;
            _remainingTime = '';
          });
          _checkInTimer?.cancel();
        } else {
          setState(() {
            final hours = remaining.inHours;
            final minutes = (remaining.inMinutes % 60);
            final seconds = (remaining.inSeconds % 60);
            
            if (hours > 0) {
              _remainingTime = '${hours}h ${minutes}m';
            } else if (minutes > 0) {
              _remainingTime = '${minutes}m ${seconds}s';
            } else {
              _remainingTime = '${seconds}s';
            }
          });
        }
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAtCapacity = _currentVenue.totalCurrentFans > 100;
    
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 600 * (1 - _slideAnimation.value)),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                
                // Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Section
                        _buildHeader(theme),
                        
                        const SizedBox(height: 24),
                        
                        // Live Activity Section
                        _buildLiveActivity(theme, isAtCapacity),
                        
                        const SizedBox(height: 24),
                        
                        // Action Buttons
                        _buildActionButtons(theme),
                        
                        if (_upcomingEvents.isNotEmpty) ...[
                          const SizedBox(height: 32),
                          _buildUpcomingEvents(theme),
                        ],
                        
                        const SizedBox(height: 24),
                        
                        // Amenities
                        if (_currentVenue.amenities.isNotEmpty) ...[
                          _buildAmenities(theme),
                          const SizedBox(height: 24),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildHeader(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _currentVenue.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _currentVenue.address,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
              if (_currentVenue.distance != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      '${_currentVenue.distance!.toStringAsFixed(1)} miles away',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (_currentVenue.isPartner)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green[400]!, Colors.green[600]!],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                const Text(
                  'Partner',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms).scale(),
      ],
    );
  }
  
  Widget _buildLiveActivity(ThemeData theme, bool isAtCapacity) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
        colors: isAtCapacity
        ? [const Color(0xFFFF6B6B).withValues(alpha: 0.2), const Color(0xFFFF6B6B).withValues(alpha: 0.3)]
        : [const Color(0xFF4FC3F7).withValues(alpha: 0.2), const Color(0xFF29B6F6).withValues(alpha: 0.3)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAtCapacity ? Colors.red[200]! : Colors.blue[200]!,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Current event
          if (_currentVenue.currentEventTitle != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.sports,
                    size: 16,
                    color: theme.primaryColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _currentVenue.currentEventTitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          
          // Fan count with animation
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedCounter(
                value: _currentVenue.totalCurrentFans,
                duration: const Duration(milliseconds: 800),
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isAtCapacity ? Colors.red[700] : theme.primaryColor,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'fans here now',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.black87,
                ),
              ),
              
              // Trending indicator
              if (_isTrendingUp || _isTrendingDown) ...[
                const SizedBox(width: 12),
                AnimatedBuilder(
                  animation: _trendController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: 1 + (_trendController.value * 0.3),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: _isTrendingUp ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isTrendingUp ? Icons.trending_up : Icons.trending_down,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
          
          // Capacity indicator
          if (isAtCapacity) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '🔥 AT CAPACITY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ).animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 2.seconds),
          ],
          
          // Team breakdown
          if (_currentVenue.currentFansByTeam.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _currentVenue.currentFansByTeam.entries.map((entry) {
                final team = Team.fromId(entry.key);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: team.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: team.primaryColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        team.abbr,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: team.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedCounter(
                        value: entry.value,
                        duration: const Duration(milliseconds: 600),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: team.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'fans',
                        style: TextStyle(
                          fontSize: 12,
                          color: team.primaryColor,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList().animate(interval: 50.ms).fadeIn().slideX(),
            ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildActionButtons(ThemeData theme) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: 1 + (_pulseAnimation.value * 0.05),
          child: Row(
            children: [
              if (!_isCheckedIn) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _handleCheckIn,
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Check In'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: null, // Disabled
                    icon: const Icon(Icons.timer),
                    label: Text("I'm Here • $_remainingTime"),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _handleLeave,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 24,
                    ),
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Leave'),
                ),
              ],
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _launchMaps(),
                icon: const Icon(Icons.directions),
                label: const Text('Directions'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildUpcomingEvents(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upcoming Events',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _upcomingEvents.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return UpcomingEventCard(
                event: _upcomingEvents[index],
                onTap: () {
                  // Handle event tap
                },
              ).animate(delay: (100 * index).ms).fadeIn().slideX();
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildAmenities(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amenities',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _currentVenue.amenities.map((amenity) {
            IconData icon;
            switch (amenity.toLowerCase()) {
              case 'tv screens':
              case 'multiple tvs':
              case 'big screen':
              case '20+ tvs':
                icon = Icons.tv;
                break;
              case 'food':
              case 'full menu':
              case 'wings':
              case 'fish & chips':
                icon = Icons.restaurant;
                break;
              case 'beer':
              case 'craft beer':
              case 'guinness on tap':
                icon = Icons.sports_bar;
                break;
              case 'outdoor seating':
                icon = Icons.deck;
                break;
              case 'pool tables':
              case 'arcade games':
                icon = Icons.sports_esports;
                break;
              case 'happy hour':
              case 'game day specials':
                icon = Icons.local_offer;
                break;
              case 'vip section':
              case 'premium seating':
                icon = Icons.star;
                break;
              case 'live music':
                icon = Icons.music_note;
                break;
              case 'family friendly':
              case 'kids menu':
                icon = Icons.family_restroom;
                break;
              case 'party rooms':
                icon = Icons.celebration;
                break;
              default:
                icon = Icons.check_circle;
            }
            
            return Chip(
              avatar: Icon(icon, size: 16),
              label: Text(
                amenity,
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: Colors.grey[100],
            );
          }).toList().animate(interval: 30.ms).fadeIn().scale(),
        ),
      ],
    );
  }
  
  Future<void> _launchMaps() async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${_currentVenue.latitude},${_currentVenue.longitude}'
    );
    
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}
