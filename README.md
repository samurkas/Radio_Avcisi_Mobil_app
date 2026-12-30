# Zonara

**Dünyanın canlı sesine bağlan.** 61 ülkeden doğrulanmış canlı radyoları gece/gündüz haritasında keşfet, dil stüdyosunda kulağını geliştir, favorilerini senkronize et ve günlük meydan okumayla ülke damgaları topla.

![Zonara’nın canlı radyo ve stüdyo arayüzü](docs/radyo-studyosu.webp)

## Zonara v2.2 Özellikleri

| Bölüm | Nasıl çalışır? |
| --- | --- |
| **Keşfet** | Güneşi takip eden canlı zaman dilimi filtreleri (`Sabah`, `Gündüz`, `Altın Saat`, `Gece`), yaklaşık yerel saat rozeti, tek dokunuşla **Sürpriz Frekans**, hızlı dil çipleri, favoriler ve son dinlenenler. |
| **Atlas** | Harici API gerektirmeyen canlı gece/gündüz çizgisi (güneş terminatörü), 61 ülke işareti, yaklaşık yerel saat, kıta/`Keşfettiklerim` filtreleri ve **Rastgele ülke** ışınlanması. |
| **Dil Stüdyosu** | Hedef dile göre konuşma/haber, müzik ve favori filtreleriyle arka planda kesintisiz canlı dinleme. |
| **Meydan Okuma** | **Günlük Av**, **Pratik** (Klasik, Harita, Sonsuz) ve **Sıralama** tek çatı altında; açıklanan istasyonu tek tıkla favorileme/dinleme ve spoiler içermeyen Günlük Av paylaşım kartı. |
| **Profil & Dünya Ses Pasaportu** | Bulut senkronizasyonlu pasaport damgaları ve **Yakalanan Şarkılar (Trackbook)** defteri, 6 kıta kırılımı, 6 kademeli kaşif rütbesi, 8 rozet, bulut favori senkronizasyonu ve iki aşamalı hesap silme. |
| **Ayarlar, Tema & Dil** | `Sistem` / `Koyu` / `Açık` tema ve canlı `Sistem` / `Türkçe` / `English` dil desteği, ses & titreşim ayarları, uyku zamanlayıcısı, beta geri bildirimi ve yasal sayfalar. |

## Uygulamayı indir ve dene

- **Doğrudan APK (1-tıkla indirme):** [GitHub Releases](https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases) sayfasından son `Zonara-v*.apk` dosyasını indirip Android telefonuna kurabilirsin.
- **CI derlemeleri ve Google Play AAB:** [Zonara Android derlemeleri](https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/build_apk.yml) altındaki `radyo-avcisi-android` (APK), `radyo-avcisi-google-play` (imzalı `.aab`) ve `radyo-avcisi-symbols` paketlerini indirebilirsin.
- **Kapalı Beta hazırlığı:** [Kapalı Beta Rehberi](docs/Kapali-Beta-Rehberi.md)

## PC'de Tarayıcı (Chrome) Önizlemesi

- **Tek tıkla canlı önizleme (GitHub Pages):** https://samurkas.github.io/Radio_Avcisi_Mobil_app/

Zonara, `web/` hedefiyle yerel olarak da PC tarayıcısında test edilebilir:

```bash
flutter run -d chrome
# veya üretim derlemesi:
flutter build web --release
```

> **Web önizleme notları:** Tarayıcıdaki CORS kuralları nedeniyle bazı canlı radyo akışları ve ICY şarkı adları Android'deki gibi açılmayabilir. Web'de Firebase/Crashlytics ve arka plan bildirim servisi (`audio_service`) devre dışı bırakılır; uygulama doğrudan **Önizleme / Misafir** modunda çalışır.

## Geliştiriciler için

Arayüz Flutter ve Dart ile yazıldı (`com.radyoavcisi.radyo_avcisi`). Radio Browser canlı istasyonları sağlar. Google ile oturumu Firebase Authentication doğrular; çökme günlükleri Android'de Firebase Crashlytics ile izlenir. Günlük turlar, kullanıcı adları, sıralamalar, favori, pasaport ve şarkı defteri senkronizasyonu, 10 dakikalık istasyon önbelleği, hesap silme ve beta geri bildirimleri **Cloudflare Workers + D1** üzerinde çalışır (`worker/`).

Herkese açık yasal sayfalar Worker üzerinden sunulur: `/gizlilik`, `/kullanim-kosullari` ve `/hesap-sil`.

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
npm test --prefix worker
flutter run --dart-define=RADIO_WORKER_URL=https://WORKER-ADIN.workers.dev
```

[Firebase ve Android imzası](docs/Firebase-Kurulumu.md) · [Cloudflare ve D1 kurulumu](docs/Cloudflare-Kurulumu.md) · [Kapalı Beta Rehberi](docs/Kapali-Beta-Rehberi.md) · [DM Sans lisansı](assets/fonts/OFL.txt)
