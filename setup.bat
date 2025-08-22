@echo off
echo ========================================
echo FLY Flutter App Setup
echo ========================================
echo.

echo Creating Flutter project structure...
flutter create . --org com.fanslikeyou --project-name fly_app --platforms ios,android

echo.
echo Installing dependencies...
flutter pub get

echo.
echo Creating asset directories...
mkdir assets\images 2>nul
mkdir assets\animations 2>nul
mkdir assets\icons 2>nul
mkdir assets\fonts 2>nul

echo.
echo ========================================
echo IMPORTANT: Firebase Configuration Required
echo ========================================
echo.
echo Please complete the following steps:
echo.
echo 1. Install FlutterFire CLI:
echo    dart pub global activate flutterfire_cli
echo.
echo 2. Configure Firebase for your project:
echo    flutterfire configure --project fly-fans-app
echo.
echo 3. Select platforms: Android and iOS
echo.
echo 4. This will generate:
echo    - lib/firebase_options.dart
echo    - google-services.json (Android)
echo    - GoogleService-Info.plist (iOS)
echo.
echo ========================================
echo.
echo After Firebase setup, run:
echo    flutter run
echo.
pause
