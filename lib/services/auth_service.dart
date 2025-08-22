import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService extends ChangeNotifier {
  static const String baseUrl = 'https://fly-worker.ryan-glomboske.workers.dev';
  static const String workerTokenKey = 'worker_jwt';
  static const String refreshTokenKey = 'refresh_token';
  
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  
  User? _firebaseUser;
  String? _workerToken;
  DateTime? _tokenExpiry;
  
  User? get firebaseUser => _firebaseUser;
  String? get workerToken => _workerToken;
  bool get isAuthenticated => _firebaseUser != null && _workerToken != null;
  
  AuthService() {
    // Listen to Firebase auth state changes
    _firebaseAuth.authStateChanges().listen(_onAuthStateChanged);
  }
  
  void _onAuthStateChanged(User? user) async {
    _firebaseUser = user;
    
    if (user != null) {
      // User signed in, get Worker JWT
      await _exchangeForWorkerToken();
    } else {
      // User signed out, clear tokens
      _workerToken = null;
      _tokenExpiry = null;
      await _secureStorage.delete(key: workerTokenKey);
      await _secureStorage.delete(key: refreshTokenKey);
    }
    
    notifyListeners();
  }
  
  /// Exchange Firebase ID token for Worker JWT
  Future<bool> _exchangeForWorkerToken() async {
    try {
      if (_firebaseUser == null) return false;
      
      // Get Firebase ID token
      final idToken = await _firebaseUser!.getIdToken();
      if (idToken == null) return false;
      
      // Exchange for Worker JWT
      final response = await http.post(
        Uri.parse('$baseUrl/auth/session'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'idToken': idToken}),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _workerToken = data['token'];
        _tokenExpiry = DateTime.now().add(const Duration(minutes: 14)); // Token valid for 15 min
        
        // Store token securely
        await _secureStorage.write(key: workerTokenKey, value: _workerToken!);
        
        // Store refresh token if provided
        if (data['refreshToken'] != null) {
          await _secureStorage.write(key: refreshTokenKey, value: data['refreshToken']);
        }
        
        notifyListeners();
        return true;
      } else {
        // Failed to exchange token
        return false;
      }
    } catch (e) {
      // Error exchanging token
      return false;
    }
  }
  
  /// Get valid Worker token (refresh if needed)
  Future<String?> getValidToken() async {
    // Check if token is still valid
    if (_workerToken != null && 
        _tokenExpiry != null && 
        _tokenExpiry!.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      return _workerToken;
    }
    
    // Token expired or about to expire, refresh it
    final success = await _exchangeForWorkerToken();
    return success ? _workerToken : null;
  }
  
  /// Sign in with email and password
  Future<bool> signInWithEmail(String email, String password) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user != null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }
  
  /// Sign up with email and password
  Future<bool> signUpWithEmail(String email, String password, String displayName) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (credential.user != null) {
        // Update display name
        await credential.user!.updateDisplayName(displayName);
        await credential.user!.reload();
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }
  
  /// Sign in with Google
  Future<bool> signInWithGoogle() async {
    try {
      // Google Sign In not yet implemented
      throw UnimplementedError('Google Sign In not yet implemented');
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }
  
  /// Sign in with Apple
  Future<bool> signInWithApple() async {
    try {
      // Apple Sign In not yet implemented
      throw UnimplementedError('Apple Sign In not yet implemented');
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }
  
  /// Sign out
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }
  
  /// Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password should be at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
  
  /// Make authenticated API call
  Future<http.Response> authenticatedRequest(
    String endpoint, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
  }) async {
    final token = await getValidToken();
    if (token == null) {
      throw Exception('Not authenticated');
    }
    
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      ...?additionalHeaders,
    };
    
    final uri = Uri.parse('$baseUrl$endpoint');
    
    switch (method) {
      case 'POST':
        return http.post(uri, headers: headers, body: json.encode(body));
      case 'PUT':
        return http.put(uri, headers: headers, body: json.encode(body));
      case 'DELETE':
        return http.delete(uri, headers: headers);
      default:
        return http.get(uri, headers: headers);
    }
  }
}
