<<<<<<< HEAD
# FLY - Fans Like You

## Auth Flow Implementation

This Flutter app implements a complete authentication flow with Firebase Auth and Cloudflare Worker JWT exchange.

## Setup Instructions

1. **Run the setup script:**
   ```bash
   setup.bat
   ```

2. **Configure Firebase:**
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --project fly-fans-app
   ```

3. **Add Firebase options import to main.dart:**
   ```dart
   import 'firebase_options.dart';
   
   // In main()
   await Firebase.initializeApp(
     options: DefaultFirebaseOptions.currentPlatform,
   );
   ```

## Auth Flow Architecture

### 1. Welcome Screen (`/welcome`)
- App introduction with animated features
- "Get Started" button leads to auth

### 2. Auth Screen (`/auth`)
- Tab-based UI for Sign In / Sign Up
- Email/password authentication
- Social auth buttons (Google/Apple) - stubs for now
- Form validation and error handling

### 3. Team Selection (`/onboarding/teams`)
- Grid-based team selector
- Search functionality
- Multiple team selection
- Saves to SharedPreferences

### 4. Location Permission (`/onboarding/location`)
- Request location access
- Graceful handling of denial
- Option to skip
- Completes onboarding flow

### 5. Home Screen (`/home`)
- Temporary placeholder
- Shows auth status
- Test API connection button
- Sign out functionality

## Authentication Service

The `AuthService` handles:
- Firebase Auth state management
- Firebase ID token → Worker JWT exchange
- Token refresh logic (15-minute expiry)
- Secure token storage
- Authenticated API requests

### API Integration

```dart
// Exchange Firebase token for Worker JWT
POST https://fly-worker.ryan-glomboske.workers.dev/auth/session
Body: { "idToken": "<firebase-id-token>" }
Response: { "token": "<worker-jwt>", "refreshToken": "<optional>" }
```

### Making Authenticated Requests

```dart
final authService = context.read<AuthService>();
final response = await authService.authenticatedRequest(
  '/venues/nearby',
  method: 'GET',
);
```

## Key Features Implemented

✅ **Firebase Authentication**
- Email/password sign in/up
- Auth state persistence
- Error handling with user-friendly messages

✅ **Worker JWT Exchange**
- Automatic token exchange on Firebase auth
- Token refresh before expiry
- Secure storage with flutter_secure_storage

✅ **Onboarding Flow**
- Team selection with search
- Location permission request
- Progress persistence
- Skip options for optional steps

✅ **Navigation Guards**
- Redirect logic based on auth state
- Onboarding completion checks
- Protected routes

✅ **Animations**
- Smooth fade-ins and slides
- Staggered animations for lists
- Interactive feedback

## Next Steps

1. **Complete Social Auth:**
   - Add google_sign_in package
   - Add sign_in_with_apple package
   - Implement OAuth flows

2. **Connect to Real Data:**
   - Fetch teams from Firestore
   - Save user preferences to backend
   - Implement user profile creation

3. **Build Main App Features:**
   - Map screen (BSL-81)
   - Venue detail sheet (BSL-82)
   - Check-in functionality (BSL-83)

## Testing the Auth Flow

1. **Create a test account:**
   - Email: test@fanslikeyou.com
   - Password: Test123!

2. **Verify JWT exchange:**
   - Check browser console for token
   - Use "Test API Connection" button
   - Should return health check response

3. **Test error scenarios:**
   - Invalid email format
   - Wrong password
   - Network disconnection

## API Endpoints Available

From Kori's backend implementation:
- `GET /health` - Health check
- `POST /auth/session` - Token exchange
- `GET /venues/nearby` - Find venues with live counts
- `POST /checkin` - Check into venue
- `POST /checkout` - Leave venue
- `GET /presence/venue/{venueId}` - Real-time fan counts

## Environment Variables

Create a `.env` file (not tracked in git):
```
API_BASE_URL=https://fly-worker.ryan-glomboske.workers.dev
FIREBASE_PROJECT_ID=fly-fans-app
```

## Troubleshooting

### Firebase not initializing
- Ensure `flutterfire configure` was run
- Check that `firebase_options.dart` exists
- Verify Firebase project ID matches

### Token exchange failing
- Check Firebase Auth is enabled in console
- Verify email/password provider is enabled
- Ensure Worker endpoint is accessible

### Location permission issues
- Test on real device (not emulator)
- Check Info.plist (iOS) for permission strings
- Verify AndroidManifest.xml permissions

## Contact

Lead Developer: Bridget Thomas
Backend: Kori Smith
Project Manager: Ryan Glomboske
=======
# FLY
Fans Like You (FLY) – sports fan meetup and venue discovery app
>>>>>>> ad748b5dc9ee8e543fb6259dc09aa149f8eede5b
