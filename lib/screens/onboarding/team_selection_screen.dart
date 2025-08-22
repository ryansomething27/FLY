import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TeamSelectionScreen extends StatefulWidget {
  const TeamSelectionScreen({super.key});

  @override
  State<TeamSelectionScreen> createState() => _TeamSelectionScreenState();
}

class _TeamSelectionScreenState extends State<TeamSelectionScreen> {
  final Set<String> _selectedTeams = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  // Sample teams data - in production, this would come from Firestore
  final List<Map<String, dynamic>> _allTeams = [
    // NFL
    {'id': 'nyj', 'name': 'New York Jets', 'league': 'NFL', 'logo': '🏈', 'city': 'New York'},
    {'id': 'buf', 'name': 'Buffalo Bills', 'league': 'NFL', 'logo': '🏈', 'city': 'Buffalo'},
    {'id': 'nyg', 'name': 'New York Giants', 'league': 'NFL', 'logo': '🏈', 'city': 'New York'},
    {'id': 'ne', 'name': 'New England Patriots', 'league': 'NFL', 'logo': '🏈', 'city': 'Boston'},
    {'id': 'dal', 'name': 'Dallas Cowboys', 'league': 'NFL', 'logo': '🏈', 'city': 'Dallas'},
    {'id': 'gb', 'name': 'Green Bay Packers', 'league': 'NFL', 'logo': '🏈', 'city': 'Green Bay'},
    {'id': 'sf', 'name': 'San Francisco 49ers', 'league': 'NFL', 'logo': '🏈', 'city': 'San Francisco'},
    {'id': 'kc', 'name': 'Kansas City Chiefs', 'league': 'NFL', 'logo': '🏈', 'city': 'Kansas City'},
    
    // NBA
    {'id': 'nyk', 'name': 'New York Knicks', 'league': 'NBA', 'logo': '🏀', 'city': 'New York'},
    {'id': 'bkn', 'name': 'Brooklyn Nets', 'league': 'NBA', 'logo': '🏀', 'city': 'Brooklyn'},
    {'id': 'lal', 'name': 'Los Angeles Lakers', 'league': 'NBA', 'logo': '🏀', 'city': 'Los Angeles'},
    {'id': 'gsw', 'name': 'Golden State Warriors', 'league': 'NBA', 'logo': '🏀', 'city': 'San Francisco'},
    {'id': 'bos', 'name': 'Boston Celtics', 'league': 'NBA', 'logo': '🏀', 'city': 'Boston'},
    {'id': 'chi', 'name': 'Chicago Bulls', 'league': 'NBA', 'logo': '🏀', 'city': 'Chicago'},
    {'id': 'mia', 'name': 'Miami Heat', 'league': 'NBA', 'logo': '🏀', 'city': 'Miami'},
    
    // MLB
    {'id': 'nyy', 'name': 'New York Yankees', 'league': 'MLB', 'logo': '⚾', 'city': 'New York'},
    {'id': 'nym', 'name': 'New York Mets', 'league': 'MLB', 'logo': '⚾', 'city': 'New York'},
    {'id': 'lad', 'name': 'Los Angeles Dodgers', 'league': 'MLB', 'logo': '⚾', 'city': 'Los Angeles'},
    {'id': 'bos_sox', 'name': 'Boston Red Sox', 'league': 'MLB', 'logo': '⚾', 'city': 'Boston'},
    {'id': 'chc', 'name': 'Chicago Cubs', 'league': 'MLB', 'logo': '⚾', 'city': 'Chicago'},
    
    // NHL
    {'id': 'nyr', 'name': 'New York Rangers', 'league': 'NHL', 'logo': '🏒', 'city': 'New York'},
    {'id': 'nyi', 'name': 'New York Islanders', 'league': 'NHL', 'logo': '🏒', 'city': 'New York'},
    {'id': 'nj', 'name': 'New Jersey Devils', 'league': 'NHL', 'logo': '🏒', 'city': 'Newark'},
    {'id': 'tor', 'name': 'Toronto Maple Leafs', 'league': 'NHL', 'logo': '🏒', 'city': 'Toronto'},
    {'id': 'mtl', 'name': 'Montreal Canadiens', 'league': 'NHL', 'logo': '🏒', 'city': 'Montreal'},
  ];
  
  List<Map<String, dynamic>> get _filteredTeams {
    if (_searchQuery.isEmpty) {
      return _allTeams;
    }
    return _allTeams.where((team) {
      final name = team['name'].toString().toLowerCase();
      final city = team['city'].toString().toLowerCase();
      final league = team['league'].toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || city.contains(query) || league.contains(query);
    }).toList();
  }
  
  Map<String, List<Map<String, dynamic>>> get _teamsByLeague {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final team in _filteredTeams) {
      final league = team['league'] as String;
      grouped.putIfAbsent(league, () => []).add(team);
    }
    return grouped;
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    if (_selectedTeams.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one team'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    // Save favorite teams to shared preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favoriteTeams', _selectedTeams.toList());
    
    // Navigate to location permission screen
    if (mounted) {
      context.go('/onboarding/location');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Pick Your Teams',
          style: TextStyle(color: Colors.black87),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                Text(
                  'Which teams do you follow?',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ).animate().fadeIn(duration: 400.ms),
                
                const SizedBox(height: 16),
                
                // Search bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search teams, cities, or leagues',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                
                const SizedBox(height: 8),
                
                // Selected count
                if (_selectedTeams.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_selectedTeams.length} team${_selectedTeams.length > 1 ? 's' : ''} selected',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ).animate().fadeIn().scale(duration: 200.ms),
              ],
            ),
          ),
          
          // Teams list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: _teamsByLeague.length,
              itemBuilder: (context, index) {
                final leagues = _teamsByLeague.keys.toList()..sort();
                final league = leagues[index];
                final teams = _teamsByLeague[league]!;
                
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // League header
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        league,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ).animate()
                      .fadeIn(delay: (300 + index * 50).ms, duration: 400.ms),
                    
                    // Teams grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 3,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: teams.length,
                      itemBuilder: (context, teamIndex) {
                        final team = teams[teamIndex];
                        final isSelected = _selectedTeams.contains(team['id']);
                        
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedTeams.remove(team['id']);
                              } else {
                                _selectedTeams.add(team['id']);
                              }
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Theme.of(context).primaryColor
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? Theme.of(context).primaryColor
                                    : Colors.grey[300]!,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    team['logo'],
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      team['name'],
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ).animate()
                            .fadeIn(
                              delay: (400 + index * 50 + teamIndex * 25).ms,
                              duration: 400.ms,
                            )
                            .scale(
                              delay: (400 + index * 50 + teamIndex * 25).ms,
                              duration: 200.ms,
                            ),
                        );
                      },
                    ),
                    
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
          
          // Continue button
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedTeams.isNotEmpty
                      ? Theme.of(context).primaryColor
                      : Colors.grey[400],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _selectedTeams.isEmpty
                      ? 'Select at least one team'
                      : 'Continue',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
