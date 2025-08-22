import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class CheckIn {
  final String userId;
  final String venueId;
  final String? eventId;
  final String? teamId;
  final DateTime checkedInAt;
  final DateTime expiresAt;
  
  CheckIn({
    required this.userId,
    required this.venueId,
    this.eventId,
    this.teamId,
    required this.checkedInAt,
    required this.expiresAt,
  });
  
  factory CheckIn.fromJson(Map<String, dynamic> json) {
    return CheckIn(
      userId: json['userId'] ?? '',
      venueId: json['venueId'] ?? '',
      eventId: json['eventId'],
      teamId: json['teamId'],
      checkedInAt: DateTime.parse(json['checkedInAt']),
      expiresAt: DateTime.parse(json['expiresAt']),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'venueId': venueId,
      'eventId': eventId,
      'teamId': teamId,
      'checkedInAt': checkedInAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
    };
  }
}

class CheckInService {
  final AuthService authService;
  static const String _checkInKey = 'current_checkin';
  
  CheckInService(this.authService);
  
  Future<CheckIn?> getCurrentCheckIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final checkInData = prefs.getString(_checkInKey);
      
      if (checkInData != null) {
        final checkIn = CheckIn.fromJson(json.decode(checkInData));
        
        // Check if expired
        if (checkIn.expiresAt.isAfter(DateTime.now())) {
          return checkIn;
        } else {
          // Clean up expired check-in
          await prefs.remove(_checkInKey);
        }
      }
    } catch (e) {
      // Error handled silently
    }
    
    return null;
  }
  
  Future<CheckIn> checkIn({
    required String venueId,
    String? eventId,
    String? teamId,
  }) async {
    try {
      final response = await authService.authenticatedRequest(
        '/checkin',
        method: 'POST',
        body: {
          'venueId': venueId,
          'eventId': eventId,
          'teamId': teamId,
        },
      );
      
      if (response.statusCode == 200) {
        final checkIn = CheckIn(
          userId: authService.firebaseUser?.uid ?? '',
          venueId: venueId,
          eventId: eventId,
          teamId: teamId,
          checkedInAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(hours: 3)),
        );
        
        // Save to local storage
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_checkInKey, json.encode(checkIn.toJson()));
        
        return checkIn;
      } else {
        throw Exception('Failed to check in: ${response.statusCode}');
      }
    } catch (e) {
      // For development, return mock check-in
      final checkIn = CheckIn(
        userId: authService.firebaseUser?.uid ?? 'mock_user',
        venueId: venueId,
        eventId: eventId,
        teamId: teamId,
        checkedInAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 3)),
      );
      
      // Save to local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_checkInKey, json.encode(checkIn.toJson()));
      
      return checkIn;
    }
  }
  
  Future<void> checkOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final checkInData = prefs.getString(_checkInKey);
      
      if (checkInData != null) {
        final checkIn = CheckIn.fromJson(json.decode(checkInData));
        
        // Call backend
        await authService.authenticatedRequest(
          '/checkout',
          method: 'POST',
          body: {
            'venueId': checkIn.venueId,
          },
        );
        
        // Clear local storage
        await prefs.remove(_checkInKey);
      }
    } catch (e) {
      // For development, just clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_checkInKey);
    }
  }
  
  Future<void> extendCheckIn({
    required String venueId,
    required Duration extension,
  }) async {
    try {
      final currentCheckIn = await getCurrentCheckIn();
      
      if (currentCheckIn != null && currentCheckIn.venueId == venueId) {
        final newExpiry = currentCheckIn.expiresAt.add(extension);
        
        final updatedCheckIn = CheckIn(
          userId: currentCheckIn.userId,
          venueId: currentCheckIn.venueId,
          eventId: currentCheckIn.eventId,
          teamId: currentCheckIn.teamId,
          checkedInAt: currentCheckIn.checkedInAt,
          expiresAt: newExpiry,
        );
        
        // Save updated check-in
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_checkInKey, json.encode(updatedCheckIn.toJson()));
      }
    } catch (e) {
      // Error handled silently
    }
  }
}
