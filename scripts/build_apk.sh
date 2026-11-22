#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> 1. Android proje dosyaları oluşturuluyor..."
flutter create . --platforms=android --org com.radyoavcisi --project-name radyo_avcisi

MANIFEST="android/app/src/main/AndroidManifest.xml"
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n    <application|' "$MANIFEST"
fi
sed -i 's/android:label="[^"]*"/android:label="Radyo Avcısı"/' "$MANIFEST"

mkdir -p android/app/src/main/res/values
cat > android/app/src/main/res/values/colors.xml << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="launch_bg_color">#0B1120</color>
</resources>
EOF
cat > android/app/src/main/res/drawable/launch_background.xml << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/launch_bg_color" />
</layer-list>
EOF

echo "==> 2. Paketler indiriliyor..."
flutter pub get

echo "==> 3. Özel uygulama ikonu üretiliyor..."
dart run flutter_launcher_icons

echo "==> 4. Analiz ve testler çalıştırılıyor..."
flutter analyze --no-fatal-infos
flutter test

echo "==> 5. Release APK derleniyor..."
flutter build apk --release

echo ""
echo "TAMAMLANDI! APK konumu:"
echo "  build/app/outputs/flutter-apk/app-release.apk"
