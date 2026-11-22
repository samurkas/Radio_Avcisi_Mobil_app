#!/usr/bin/env bash
set -euo pipefail

echo "==> 1. Android proje dosyaları oluşturuluyor..."
flutter create . --platforms=android --org com.radyoavcisi --project-name radyo_avcisi

MANIFEST="android/app/src/main/AndroidManifest.xml"
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  sed -i 's/<application/<uses-permission android:name="android.permission.INTERNET"\/>\n    <application/' "$MANIFEST"
fi
sed -i 's/android:label="[^"]*"/android:label="Radyo Avcısı"/' "$MANIFEST"

echo "==> 2. Paketler indiriliyor..."
flutter pub get

echo "==> 3. Birim testleri çalıştırılıyor..."
flutter test

echo "==> 4. Release APK derleniyor..."
flutter build apk --release

echo ""
echo "TAMAMLANDI! APK konumu:"
echo "  build/app/outputs/flutter-apk/app-release.apk"
