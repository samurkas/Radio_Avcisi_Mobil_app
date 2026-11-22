@echo off
setlocal
cd /d "%~dp0.."

echo ==^> 1. Android proje dosyalari olusturuluyor...
call flutter create . --platforms=android --org com.radyoavcisi --project-name radyo_avcisi

echo ==^> 2. AndroidManifest.xml izinleri ve uygulama adi ayarlaniyor...
powershell -NoProfile -Command "$p='android/app/src/main/AndroidManifest.xml'; $c=Get-Content $p -Raw; if ($c -notmatch 'android.permission.INTERNET') { $c=$c -replace '<application', '<uses-permission android:name=\"android.permission.INTERNET\"/>`r`n    <uses-permission android:name=\"android.permission.ACCESS_NETWORK_STATE\"/>`r`n    <application' }; $c=$c -replace 'android:label=\"[^\"]*\"', 'android:label=\"Radyo Avcısı\"'; Set-Content -Path $p -Value $c -Encoding UTF8"

echo ==^> 3. Paketler indiriliyor...
call flutter pub get

echo ==^> 4. Ozel uygulama ikonu uretiliyor...
call dart run flutter_launcher_icons

echo ==^> 5. Testler calistiriliyor...
call flutter test

echo ==^> 6. Release APK derleniyor...
call flutter build apk --release

echo.
echo TAMAMLANDI! APK konumu:
echo   build\app\outputs\flutter-apk\app-release.apk
pause
