import 'package:flutter/material.dart';

class Team {
  final String id;
  final String name;
  final String abbr;
  final String league;
  final String? logoUrl;
  final Color primaryColor;
  final Color secondaryColor;
  final String city;
  
  Team({
    required this.id,
    required this.name,
    required this.abbr,
    required this.league,
    this.logoUrl,
    required this.primaryColor,
    required this.secondaryColor,
    required this.city,
  });
  
  // Factory constructor to create from team ID (temporary until we fetch from Firestore)
  factory Team.fromId(String id) {
    // Mock data for common teams
    final teams = {
      'nfl_jets': Team(
        id: 'nfl_jets',
        name: 'New York Jets',
        abbr: 'NYJ',
        league: 'NFL',
        primaryColor: const Color(0xFF115740),
        secondaryColor: Colors.white,
        city: 'New York',
      ),
      'nfl_giants': Team(
        id: 'nfl_giants',
        name: 'New York Giants',
        abbr: 'NYG',
        league: 'NFL',
        primaryColor: const Color(0xFF0B2265),
        secondaryColor: const Color(0xFFA71930),
        city: 'New York',
      ),
      'nfl_bills': Team(
        id: 'nfl_bills',
        name: 'Buffalo Bills',
        abbr: 'BUF',
        league: 'NFL',
        primaryColor: const Color(0xFF00338D),
        secondaryColor: const Color(0xFFC60C30),
        city: 'Buffalo',
      ),
      'nfl_patriots': Team(
        id: 'nfl_patriots',
        name: 'New England Patriots',
        abbr: 'NE',
        league: 'NFL',
        primaryColor: const Color(0xFF002244),
        secondaryColor: const Color(0xFFC60C30),
        city: 'Boston',
      ),
      'nfl_cowboys': Team(
        id: 'nfl_cowboys',
        name: 'Dallas Cowboys',
        abbr: 'DAL',
        league: 'NFL',
        primaryColor: const Color(0xFF003594),
        secondaryColor: const Color(0xFF869397),
        city: 'Dallas',
      ),
      'nba_knicks': Team(
        id: 'nba_knicks',
        name: 'New York Knicks',
        abbr: 'NYK',
        league: 'NBA',
        primaryColor: const Color(0xFF006BB6),
        secondaryColor: const Color(0xFFF58426),
        city: 'New York',
      ),
      'nba_nets': Team(
        id: 'nba_nets',
        name: 'Brooklyn Nets',
        abbr: 'BKN',
        league: 'NBA',
        primaryColor: Colors.black,
        secondaryColor: Colors.white,
        city: 'Brooklyn',
      ),
      'nba_lakers': Team(
        id: 'nba_lakers',
        name: 'Los Angeles Lakers',
        abbr: 'LAL',
        league: 'NBA',
        primaryColor: const Color(0xFF552583),
        secondaryColor: const Color(0xFFFDB927),
        city: 'Los Angeles',
      ),
      'nba_warriors': Team(
        id: 'nba_warriors',
        name: 'Golden State Warriors',
        abbr: 'GSW',
        league: 'NBA',
        primaryColor: const Color(0xFF1D428A),
        secondaryColor: const Color(0xFFFFC72C),
        city: 'San Francisco',
      ),
      'mlb_yankees': Team(
        id: 'mlb_yankees',
        name: 'New York Yankees',
        abbr: 'NYY',
        league: 'MLB',
        primaryColor: const Color(0xFF003087),
        secondaryColor: Colors.white,
        city: 'New York',
      ),
      'mlb_mets': Team(
        id: 'mlb_mets',
        name: 'New York Mets',
        abbr: 'NYM',
        league: 'MLB',
        primaryColor: const Color(0xFF002D72),
        secondaryColor: const Color(0xFFFF5910),
        city: 'New York',
      ),
      'nhl_rangers': Team(
        id: 'nhl_rangers',
        name: 'New York Rangers',
        abbr: 'NYR',
        league: 'NHL',
        primaryColor: const Color(0xFF0038A8),
        secondaryColor: const Color(0xFFCE1126),
        city: 'New York',
      ),
      'nhl_islanders': Team(
        id: 'nhl_islanders',
        name: 'New York Islanders',
        abbr: 'NYI',
        league: 'NHL',
        primaryColor: const Color(0xFF00539B),
        secondaryColor: const Color(0xFFF47D30),
        city: 'New York',
      ),
    };
    
    return teams[id] ?? Team(
      id: id,
      name: id,
      abbr: id.substring(0, 3).toUpperCase(),
      league: 'Unknown',
      primaryColor: Colors.blue,
      secondaryColor: Colors.white,
      city: 'Unknown',
    );
  }
  
  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      abbr: json['abbr'] ?? '',
      league: json['league'] ?? '',
      logoUrl: json['logoUrl'],
      primaryColor: Color(json['primaryColor'] ?? 0xFF000000),
      secondaryColor: Color(json['secondaryColor'] ?? 0xFFFFFFFF),
      city: json['city'] ?? '',
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'abbr': abbr,
      'league': league,
      'logoUrl': logoUrl,
      'primaryColor': (primaryColor.alpha << 24) | 
                      (primaryColor.red << 16) | 
                      (primaryColor.green << 8) | 
                      primaryColor.blue,
      'secondaryColor': (secondaryColor.alpha << 24) | 
                        (secondaryColor.red << 16) | 
                        (secondaryColor.green << 8) | 
                        secondaryColor.blue,
      'city': city,
    };
  }
}
