import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/auth_service.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/onboarding/team_selection_screen.dart';
import 'screens/onboarding/location_permission_screen.dart';
import 'screens/map/map_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const FlyApp());
}

class FlyApp extends StatelessWidget {
  const FlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: MaterialApp.router(
        title: 'FLY - Fans Like You',
        theme: ThemeData(
          primaryColor: Colors.blue[700],
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue[700]!,
            primary: Colors.blue[700]!,
          ),
          useMaterial3: true,
        ),
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

// Router configuration
final _router = GoRouter(
  initialLocation: '/welcome',
  redirect: (context, state) async {
    final authService = context.read<AuthService>();
    final isAuthenticated = authService.isAuthenticated;
    final prefs = await SharedPreferences.getInstance();
    final onboardingComplete = prefs.getBool('onboardingComplete') ?? false;
    
    final path = state.uri.path;
    
    // If not authenticated and not on auth pages, redirect to welcome
    if (!isAuthenticated && 
        !path.startsWith('/welcome') && 
        !path.startsWith('/auth')) {
      return '/welcome';
    }
    
    // If authenticated but onboarding not complete, redirect to onboarding
    if (isAuthenticated && 
        !onboardingComplete && 
        !path.startsWith('/onboarding')) {
      // Check if they've selected teams
      final favoriteTeams = prefs.getStringList('favoriteTeams');
      if (favoriteTeams == null || favoriteTeams.isEmpty) {
        return '/onboarding/teams';
      }
      return '/onboarding/location';
    }
    
    // If authenticated and onboarding complete, but on auth pages, redirect to home
    if (isAuthenticated && 
        onboardingComplete && 
        (path.startsWith('/welcome') || 
         path.startsWith('/auth') || 
         path.startsWith('/onboarding'))) {
      return '/home';
    }
    
    return null;
  },
  routes: [
    // Auth routes
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/auth',
      builder: (context, state) => const AuthScreen(),
    ),
    
    // Onboarding routes
    GoRoute(
      path: '/onboarding/teams',
      builder: (context, state) => const TeamSelectionScreen(),
    ),
    GoRoute(
      path: '/onboarding/location',
      builder: (context, state) => const LocationPermissionScreen(),
    ),
    
    // Main app routes
    GoRoute(
      path: '/home',
      builder: (context, state) => const MapScreen(),
    ),
  ],
);


