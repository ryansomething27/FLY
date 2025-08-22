class Event {
  final String id;
  final String teamId;
  final String league;
  final DateTime startTime;
  final DateTime endTime;
  final String venueId;
  final String title;
  final String? source;
  final int? maxCapacity;
  
  Event({
    required this.id,
    required this.teamId,
    required this.league,
    required this.startTime,
    required this.endTime,
    required this.venueId,
    required this.title,
    this.source,
    this.maxCapacity,
  });
  
  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'] ?? '',
      teamId: json['teamId'] ?? '',
      league: json['league'] ?? '',
      startTime: DateTime.parse(json['startTime']),
      endTime: DateTime.parse(json['endTime']),
      venueId: json['venueId'] ?? '',
      title: json['title'] ?? '',
      source: json['source'],
      maxCapacity: json['maxCapacity'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teamId': teamId,
      'league': league,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'venueId': venueId,
      'title': title,
      'source': source,
      'maxCapacity': maxCapacity,
    };
  }
  
  // Helper to get time until event
  String get timeUntil {
    final now = DateTime.now();
    final difference = startTime.difference(now);
    
    if (difference.isNegative) {
      return 'Started';
    }
    
    if (difference.inDays > 0) {
      return 'In ${difference.inDays} day${difference.inDays > 1 ? 's' : ''}';
    } else if (difference.inHours > 0) {
      return 'In ${difference.inHours} hour${difference.inHours > 1 ? 's' : ''}';
    } else if (difference.inMinutes > 0) {
      return 'In ${difference.inMinutes} min';
    } else {
      return 'Starting soon';
    }
  }
  
  // Check if event is live
  bool get isLive {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }
  
  // Check if event is today
  bool get isToday {
    final now = DateTime.now();
    return startTime.year == now.year &&
           startTime.month == now.month &&
           startTime.day == now.day;
  }
  
  // Format start time
  String get formattedStartTime {
    final hour = startTime.hour;
    final minute = startTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    
    return '$displayHour:$minute $period';
  }
}
