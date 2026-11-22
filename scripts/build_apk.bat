@echo off
setlocal

echo ==^> 1. Android proje dosyalari olusturuluyor...
call flutter create . --platforms=android --org com.radyoavcisi --project-name radyo_avcisi

echo ==^> 2. AndroidManifest.xml Internet izni ekleniyor...
powershell -NoProfile -Command "$p='android/app/src/main/AndroidManifest.xml'; $c=Get-Content $p -Raw; if ($c -notmatch 'android.permission.INTERNET') { $c=$c -replace '<application', '<uses-permission android:name=\"android.permission.INTERNET\"/>`r`n    <application' }; $c=$c -replace 'android:label=\"[^\"]*\"', 'android:label=\"Radyo Avcısı\"'; Set-Content -Path $p -Value $c -Encoding UTF8"

echo ==^> 3. Paketler indiriliyor...
call flutter pub get

echo ==^> 4. Birim testleri calistiriliyor...
call flutter test

echo ==^> 5. Release APK derleniyor...
call flutter build apk --release

echo.
echo TAMAMLANDI! APK konumu:
echo   build\app\outputs\flutter-apk\app-release.apk
pause
