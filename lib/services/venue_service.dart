import 'dart:convert';
import '../models/venue.dart';
import 'auth_service.dart';

class VenueService {
  final AuthService _authService;
  
  VenueService(this._authService);
  
  // Getter for authService so CheckInService can access it
  AuthService get authService => _authService;
  
  Future<List<Venue>> getNearbyVenues({
    required double lat,
    required double lng,
    double radiusKm = 10,
    String? teamId,
    String? timeFilter,
  }) async {
    try {
      // Build query parameters
      final queryParams = {
        'lat': lat.toString(),
        'lng': lng.toString(),
        'radiusKm': radiusKm.toString(),
      };
      
      if (teamId != null) {
        queryParams['teamId'] = teamId;
      }
      
      if (timeFilter != null) {
        queryParams['timeFilter'] = timeFilter;
      }
      
      final response = await _authService.authenticatedRequest(
        '/venues/nearby?${Uri(queryParameters: queryParams).query}',
        method: 'GET',
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final venuesList = data['venues'] as List? ?? [];
        
        return venuesList
          .map((venueJson) => Venue.fromJson(venueJson))
          .toList();
      } else {
        throw Exception('Failed to load venues: ${response.statusCode}');
      }
    } catch (e) {
      // Return mock data for development
      return _getMockVenues(lat, lng);
    }
  }
  
  Future<Venue?> getVenueDetails(String venueId) async {
    try {
      final response = await _authService.authenticatedRequest(
        '/venues/$venueId',
        method: 'GET',
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Venue.fromJson(data);
      } else {
        throw Exception('Failed to load venue details: ${response.statusCode}');
      }
    } catch (e) {
      // Error handled silently
      return null;
    }
  }
  
  Future<Map<String, int>> getVenuePresence(String venueId) async {
    try {
      final response = await _authService.authenticatedRequest(
        '/presence/venue/$venueId',
        method: 'GET',
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final presence = data['presence'] as Map<String, dynamic>? ?? {};
        
        return presence.map((key, value) => MapEntry(key, (value as num).toInt()));
      } else {
        throw Exception('Failed to load venue presence: ${response.statusCode}');
      }
    } catch (e) {
      // Error handled silently
      return {};
    }
  }
  
  // Mock data for development
  List<Venue> _getMockVenues(double lat, double lng) {
    return [
      Venue(
        id: 'venue_1',
        name: "Murphy's Pub",
        address: '123 Main St, New York, NY 10001',
        latitude: lat + 0.01,
        longitude: lng - 0.01,
        isPartner: true,
        amenities: ['TV Screens', 'Food', 'Beer', 'Outdoor Seating'],
        currentFansByTeam: {
          'nfl_jets': 15,
          'nfl_giants': 8,
          'nba_knicks': 3,
        },
        totalCurrentFans: 26,
        currentEventTitle: 'Jets vs Patriots',
        photos: [],
        distance: 0.5,
      ),
      Venue(
        id: 'venue_2',
        name: 'Sports Central Bar & Grill',
        address: '456 Broadway, New York, NY 10002',
        latitude: lat - 0.008,
        longitude: lng + 0.012,
        isPartner: true,
        amenities: ['Multiple TVs', 'Full Menu', 'Happy Hour', 'Pool Tables'],
        currentFansByTeam: {
          'nfl_giants': 22,
          'nfl_jets': 5,
          'mlb_yankees': 10,
        },
        totalCurrentFans: 37,
        currentEventTitle: 'Giants vs Eagles',
        photos: [],
        distance: 0.8,
      ),
      Venue(
        id: 'venue_3',
        name: 'The Local Taphouse',
        address: '789 3rd Ave, New York, NY 10003',
        latitude: lat + 0.015,
        longitude: lng + 0.008,
        isPartner: false,
        amenities: ['Craft Beer', 'Wings', 'Big Screen'],
        currentFansByTeam: {
          'nba_knicks': 12,
          'nba_nets': 7,
        },
        totalCurrentFans: 19,
        currentEventTitle: 'Knicks vs Celtics',
        photos: [],
        distance: 1.2,
      ),
      Venue(
        id: 'venue_4',
        name: 'Champions Sports Bar',
        address: '321 Park Ave, New York, NY 10004',
        latitude: lat - 0.02,
        longitude: lng - 0.015,
        isPartner: true,
        amenities: ['Premium Seating', '20+ TVs', 'VIP Section', 'Game Day Specials'],
        currentFansByTeam: {
          'nfl_bills': 45,
          'nfl_jets': 20,
          'nfl_patriots': 15,
        },
        totalCurrentFans: 80,
        currentEventTitle: 'Bills vs Dolphins',
        photos: [],
        distance: 1.5,
      ),
      Venue(
        id: 'venue_5',
        name: "O'Malley's Irish Pub",
        address: '555 Lexington Ave, New York, NY 10005',
        latitude: lat + 0.005,
        longitude: lng - 0.018,
        isPartner: false,
        amenities: ['Guinness on Tap', 'Fish & Chips', 'Live Music'],
        currentFansByTeam: {
          'mlb_mets': 8,
          'mlb_yankees': 14,
        },
        totalCurrentFans: 22,
        photos: [],
        distance: 1.8,
      ),
      Venue(
        id: 'venue_6',
        name: 'GameTime Restaurant',
        address: '999 Madison Ave, New York, NY 10006',
        latitude: lat + 0.025,
        longitude: lng + 0.003,
        isPartner: true,
        amenities: ['Family Friendly', 'Kids Menu', 'Arcade Games', 'Party Rooms'],
        currentFansByTeam: {
          'nhl_rangers': 9,
          'nhl_islanders': 6,
          'nfl_giants': 11,
        },
        totalCurrentFans: 26,
        currentEventTitle: 'Rangers vs Devils',
        photos: [],
        distance: 2.1,
      ),
    ];
  }
}
