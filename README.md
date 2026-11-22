# Radyo Avcısı (Flutter — Tüm 6 Faz Tamamlandı)

Ses odaklı canlı dünya radyosu tahmin oyunu (**Sesli GeoGuessr**). Tüm 6 faz eksiksiz olarak kodlanmıştır.

## İçerdiği Özellikler
- **Faz 1:** 6 kıtaya dengeli 60 ülke veri tabanı, HTTPS yedek istasyon listesi, Mulberry32 günlük deterministik PRNG ve aynı kıtadan akıllı çeldirici üretici.
- **Faz 2:** `de1` / `nl1` / `at1` yedekli Radio Browser API istemcisi, 2 saniyelik HTTP GET + ilk bayt okuma akış doğrulayıcı ve arka plan ön yükleme tampon kuyruğu.
- **Faz 3:** `just_audio` canlı ses motoru, anti-spoiler tasarım, retro animasyonlu frekans/ekolayzır kadranı, 20 sn sayaç, +10 sn tekrar dinleme, ses çubuğu ve "Yayın Sessiz / Değiştir" güvenlik butonu.
- **Faz 4:** 5 turluk Klasik 4 Şıklı Mod, şartnameye birebir puanlama matematiği, tur açıklama kartı (radyo çalmaya devam eder) ve oyun sonu özet ekranı.
- **Faz 5:** Günlük Av (Daily Challenge), `SharedPreferences` seri/istatistik kaydı, Wordle tarzı emoji skor paylaşımı, Sonsuz Mod (3 can) ve interaktif `flutter_map` Harita Modu (Haversine mesafe puanlaması).
- **Faz 6:** Akış kopmalarında otomatik kurtarma, ağ hata ekranları, klavye 1-2-3-4 kısayol desteği ve birim testleri.

## APK Dosyasını Üretmenin 2 Kolay Yolu

### Yöntem 1: Kendi Bilgisayarında (Ubuntu veya Windows)
Bilgisayarında Flutter SDK kuruluysa proje klasöründe tek komut çalıştırman yeterli:

- **Ubuntu / Linux:**
  ```bash
  chmod +x scripts/build_apk.sh
  ./scripts/build_apk.sh
  ```
- **Windows:**
  `scripts/build_apk.bat` dosyasına çift tıkla (veya CMD'den çalıştır).

Çıktı dosyası: `build/app/outputs/flutter-apk/app-release.apk`

### Yöntem 2: Bilgisayara Hiçbir Şey Kurmadan (GitHub Actions ile 3 Dakikada)
1. GitHub'da yeni bir repo aç ve bu ZIP içindeki tüm dosyaları (`.github` klasörü dahil) yükle.
2. Repo sayfasında **Actions** sekmesine gir ve **Build Android APK (Radyo Avcisi)** iş akışını çalıştır.
3. Yaklaşık 2-3 dakika sonra sayfanın en altında oluşan **radyo-avcisi-release-apk** dosyasını indirip telefonuna kur.
