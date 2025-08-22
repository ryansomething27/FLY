@echo off
echo ========================================
echo Cleaning FLY Flutter Project
echo ========================================
echo.

echo Cleaning Flutter build cache...
flutter clean

echo.
echo Getting packages...
flutter pub get

echo.
echo Clearing Gradle cache (Android)...
cd android
if exist gradlew.bat (
    gradlew.bat clean
) else (
    echo Gradlew not found, skipping Gradle clean
)
cd ..

echo.
echo ========================================
echo Clean complete! Try running again with:
echo    flutter run
echo ========================================
echo.
pause