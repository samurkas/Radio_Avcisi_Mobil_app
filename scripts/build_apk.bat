@echo off
setlocal
cd /d "%~dp0.."
call flutter pub get
if errorlevel 1 exit /b 1
call flutter analyze --no-fatal-infos
if errorlevel 1 exit /b 1
call flutter test
if errorlevel 1 exit /b 1
call flutter build apk --release
if errorlevel 1 exit /b 1
echo APK: build\app\outputs\flutter-apk\app-release.apk
