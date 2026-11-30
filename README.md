# Radyo Avcısı

Google girişiyle ücretsiz Günlük Av ve sıralamaları açmak için [Cloudflare kurulum rehberini](docs/Cloudflare-Kurulumu.md) izle.

Canlı bir yayını dinle ve hangi ülkeden geldiğini tahmin et. Android için geliştirilen Radyo Avcısı 2.0, günlük yarışmayı, serbest oyunları, dil pratiğini ve dünya sıralamasını dört sekmede bir araya getirir.

![Günlük Av, Rastgele ve Dil Atölyesi ekranları](docs/radyo-studyosu.webp)

| Menü | Ne yapabilirsin? |
| --- | --- |
| Günlük | Google hesabınla günün beş yayınını çöz. Aynı gün kaldığın turdan devam et. |
| Rastgele | Klasik, harita ve sonsuz modlarını istediğin kadar oyna. |
| Dil Atölyesi | On dilden birini seç, o dildeki radyo kanallarını dinle. |
| Sıralama | Günlük, haftalık ve aylık toplamları ve kendi puanını gör. |

## Başlangıç

Flutter 3.50.1 ile `flutter pub get` ve `flutter run` çalıştır. Android proje dosyaları repoya dahildir. Kendi Firebase Android yapılandırmanı ekleyene kadar uygulama rastgele oyunu ve dil radyolarını önizlemede sunar.

Google oturumu, sunucu dağıtımı, Android imzası ve cihazda test adımları için [Türkçe Firebase kurulum rehberini](docs/Firebase-Kurulumu.md) kullan. Önceki sürümden gelen serbest oyun ayarları ve yerel istatistikler aynı Android paketinde korunur.

## Derleme ve doğrulama

- Windows için `scripts\build_apk.bat`, Linux için `bash scripts/build_apk.sh`.
- APK çıktısı `build/app/outputs/flutter-apk/app-release.apk`.
- Flutter kontrolleri `flutter analyze --no-fatal-infos` ve `flutter test`.
- Sunucu testleri `npm ci --prefix functions` ve `npm test --prefix functions`.
- Firebase emülatöründe `firebase emulators:exec --only firestore --project demo-radio "npm test --prefix functions"`.

Flutter ve Dart arayüzü, Radio Browser istasyon dizini, Google üzerinden Firebase Authentication, Firestore ve Node.js Cloud Functions kullanılır. Tasarımda özgün istasyon amblemi, uygulamaya özel dört menü ikonu ve DM Sans bulunur. [Yazı tipi lisansı](assets/fonts/OFL.txt)
