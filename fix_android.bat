@echo off
echo ========================================
echo Fixing Android Build Issues
echo ========================================
echo.

echo Cleaning Flutter build cache...
flutter clean

echo.
echo Cleaning Gradle cache...
cd android
if exist gradlew.bat (
    echo Running Gradle clean...
    gradlew.bat clean
    echo Running Gradle build...
    gradlew.bat build
) else (
    echo Creating Gradle wrapper...
    gradle wrapper
)
cd ..

echo.
echo Getting packages...
flutter pub get

echo.
echo ========================================
echo Build issues fixed! Now run:
echo    flutter run
echo ========================================
echo.
pause