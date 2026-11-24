@echo off
setlocal
cd /d "%~dp0.."

echo ==^> 1. Android proje dosyalari olusturuluyor...
call flutter create . --platforms=android --org com.radyoavcisi --project-name radyo_avcisi
if errorlevel 1 exit /b 1

echo ==^> 2. AndroidManifest.xml izinleri ve uygulama adi ayarlaniyor...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0configure_manifest.ps1"
if errorlevel 1 exit /b 1

echo ==^> 3. Paketler indiriliyor...
call flutter pub get
if errorlevel 1 exit /b 1

echo ==^> 4. Ozel uygulama ikonu uretiliyor...
call dart run flutter_launcher_icons
if errorlevel 1 exit /b 1

echo ==^> 5. Testler calistiriliyor...
call flutter test
if errorlevel 1 exit /b 1

echo ==^> 6. Release APK derleniyor...
call flutter build apk --release
if errorlevel 1 exit /b 1

echo.
echo TAMAMLANDI! APK konumu:
echo   build\app\outputs\flutter-apk\app-release.apk
pause
