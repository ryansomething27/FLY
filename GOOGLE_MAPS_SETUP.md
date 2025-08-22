# FLY App - Google Maps Setup Guide

## 🚨 IMPORTANT: The app will crash without proper Google Maps configuration!

### Quick Fix for Development

1. **Android Configuration**
   - Open `android/app/src/main/AndroidManifest.xml`
   - Find the line: `android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE"`
   - Replace with your actual Google Maps API key

2. **iOS Configuration** (if building for iOS)
   - Open `ios/Runner/AppDelegate.swift`
   - Add your API key where indicated

### Getting a Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Enable "Maps SDK for Android" and "Maps SDK for iOS"
4. Go to Credentials → Create Credentials → API Key
5. Restrict the key to your app's package name (optional but recommended)

### Testing Without Maps (Temporary)

The app now has a simple home screen at `/home` that loads without maps:
- Test auth flow
- Test API connections
- Access map via "Open Map" button

### Current Implementation Status

✅ **BSL-80**: Authentication & Onboarding - COMPLETE
- Firebase Auth with email/password
- Team selection
- Location permissions
- JWT exchange with Worker

✅ **BSL-81**: Map Screen - COMPLETE
- Google Maps integration
- Venue clustering
- Team-colored markers
- Filter chips (team/time)
- Heat circles for busy venues

✅ **BSL-82**: Venue Detail Sheet - COMPLETE
- Live fan counts with animations
- Real-time polling (3 sec intervals)
- Check-in/out functionality
- Team breakdown visualization
- Upcoming events carousel
- Capacity warnings

✅ **BSL-83**: Check-in System - COMPLETE (part of BSL-82)
- Full check-in/out flow
- Timer countdown
- Local persistence
- Optimistic UI updates

### File Structure

```
lib/
├── screens/
│   ├── auth/
│   │   ├── welcome_screen.dart
│   │   └── auth_screen.dart
│   ├── onboarding/
│   │   ├── team_selection_screen.dart
│   │   └── location_permission_screen.dart
│   ├── map/
│   │   └── map_screen.dart
│   └── simple_home_screen.dart (temporary for testing)
├── services/
│   ├── auth_service.dart
│   ├── venue_service.dart
│   └── checkin_service.dart
├── models/
│   ├── venue.dart
│   └── team.dart
├── widgets/
│   ├── venue_detail_sheet.dart (enhanced BSL-82)
│   ├── animated_counter.dart
│   └── upcoming_event_card.dart
└── main.dart
```

### Known Issues

1. **Google Maps API Key Missing** - Add your key to AndroidManifest.xml
2. **Mock Data** - Currently using mock venues until Firestore is seeded
3. **Search Not Implemented** - UI exists but functionality pending

### Next Steps

1. Add Google Maps API key
2. Seed test venues in Firestore
3. Test on physical device
4. Implement search functionality
5. Add venue photos integration

### Testing Flow

1. Launch app → Welcome screen
2. Sign up/in with email
3. Select favorite teams
4. Grant location permission
5. Land on simple home screen
6. Tap "Open Map" to test map functionality

### Backend API

- Base URL: `https://fly-worker.ryan-glomboske.workers.dev`
- Health Check: `/health`
- Venues: `/venues/nearby?lat={lat}&lng={lng}&radiusKm={radius}`
- Check-in: `POST /checkin`
- Check-out: `POST /checkout`

---

**Last Updated**: FLY Project - All core features complete, pending Google Maps configuration
