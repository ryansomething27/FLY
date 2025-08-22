class Venue {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String? placeId;
  final bool isPartner;
  final List<String> amenities;
  final List<String> photos;
  final Map<String, int> currentFansByTeam;
  final int totalCurrentFans;
  final String? currentEventId;
  final String? currentEventTitle;
  final double? distance;
  
  Venue({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.placeId,
    this.isPartner = false,
    this.amenities = const [],
    this.photos = const [],
    this.currentFansByTeam = const {},
    this.totalCurrentFans = 0,
    this.currentEventId,
    this.currentEventTitle,
    this.distance,
  });
  
  factory Venue.fromJson(Map<String, dynamic> json) {
    // Handle currentFansByTeam which comes as Map<String, dynamic>
    final fansByTeam = <String, int>{};
    if (json['currentFansByTeam'] != null) {
      (json['currentFansByTeam'] as Map<String, dynamic>).forEach((key, value) {
        fansByTeam[key] = (value as num).toInt();
      });
    }
    
    return Venue(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      latitude: (json['latitude'] ?? json['lat'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? json['lng'] ?? 0.0).toDouble(),
      placeId: json['placeId'],
      isPartner: json['isPartner'] ?? false,
      amenities: List<String>.from(json['amenities'] ?? []),
      photos: List<String>.from(json['photos'] ?? []),
      currentFansByTeam: fansByTeam,
      totalCurrentFans: json['totalCurrentFans'] ?? 0,
      currentEventId: json['currentEventId'],
      currentEventTitle: json['currentEventTitle'],
      distance: json['distance']?.toDouble(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'placeId': placeId,
      'isPartner': isPartner,
      'amenities': amenities,
      'photos': photos,
      'currentFansByTeam': currentFansByTeam,
      'totalCurrentFans': totalCurrentFans,
      'currentEventId': currentEventId,
      'currentEventTitle': currentEventTitle,
      'distance': distance,
    };
  }
  
  // Helper to get the dominant team at this venue
  String? get dominantTeam {
    if (currentFansByTeam.isEmpty) return null;
    
    var sortedTeams = currentFansByTeam.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedTeams.first.key;
  }
  
  // Helper to get fan count for a specific team
  int fansForTeam(String teamId) {
    return currentFansByTeam[teamId] ?? 0;
  }
}
