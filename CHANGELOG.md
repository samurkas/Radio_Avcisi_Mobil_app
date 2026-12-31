# Sürüm Notları (Changelog)

Bu dosyada **Radyo Avcısı** (`com.radyoavcisi.radyo_avcisi`) projesindeki önemli değişiklikler sürüm sırasıyla belgelenir.

## [2.2.1+9] — 2026-12-31
### Marka & GitHub Vitrini
- Uygulama adı Android, Web, Cloudflare Worker yasal sayfaları, liderlik tablosu varsayılan takma adı (`Avcı ...`), geri bildirim ve keşif ekranlarında yeniden **Radyo Avcısı** olarak sabitlendi.
- Kaşif rütbesi 35 ülke kademesi **Radyo Ustası / Radio Master** olarak güncellendi.
- `worker/privacy.html` ve `worker/delete-account.html` sayfalarına **Dünya Ses Pasaportu** (`passport_stamps`) ve **Yakalanan Şarkılar** (`saved_tracks`) bildirimleri eklendi.
- `worker/core.mjs` ayrılmış kullanıcı adları listesine `radioavcisi` ve `radio_avcisi` eklendi (`zonara` taklit koruması korundu).
- Otomatik **GitHub Release** iş akışı (`.github/workflows/release.yml`), `CHANGELOG.md`, GitHub issue/PR şablonları, yenilenen `README.md`, hero banner ve gerçek ekran görüntüleri eklendi.
- `docs/Kapali-Beta-Rehberi.md`, `docs/Cloudflare-Kurulumu.md` ve `docs/Firebase-Kurulumu.md` v2.2 mimarisine göre güncellendi.

## [2.2.0+8] — 2026-12-30
### Sprint 4: Yaşayan Dünya, Küresel Senkronizasyon & Web Önizleme
- **Güneşi Takip Eden Keşfet:** `Sabah`, `Gündüz`, `Altın Saat` ve `Gece` canlı zaman dilimi filtreleri ve her kartta yaklaşık yerel saat rozeti.
- **Yakalanan Şarkılar (Trackbook):** Canlı ICY parça başlığını kaydetme, bulut senkronizasyonu (`0004_passport_and_tracks.sql` & `/radioTracks`) ve tek dokunuşla YouTube Music / Spotify araması.
- **Bulut Pasaport Senkronizasyonu:** `/radioPassport` ucu ile keşfedilen ülkelerin cihazlar arası çift yönlü senkronizasyonu.
- **Sıfır Bağımlılıklı TR/EN Yerelleştirme:** `LocaleController`, `AppStrings` ve `ZonaraLocaleScope` ile `Sistem` / `Türkçe` / `English` canlı dil geçişi.
- **8 Yeni Küresel Yedek İstasyon:** `JP`, `KR`, `AU`, `BR`, `AR`, `MX`, `IT`, `GR` ülkeleri için doğrulanmış yedek akışlar.
- **Flutter Web & GitHub Pages:** `web/` hedefi, CORS güvenli `RadioBrowserService` / `StreamValidatorService`, koşullu DNS yansısı ve `https://samurkas.github.io/Radio_Avcisi_Mobil_app/` canlı web önizlemesi.

## [2.1.0+7] — 2026-12-29
### Sprint 1–3: Ürün Dönüşümü, 61 Ülke & Kapalı Beta Hazırlığı
- **Cloudflare Workers + D1 Altyapısı:** Günlük Av, sıralamalar, kullanıcı adı moderasyonu, 10 dakikalık istasyon önbelleği, favori senkronizasyonu, iki aşamalı hesap silme, beta geri bildirimleri ve yasal sayfalar (`/gizlilik`, `/kullanim-kosullari`, `/hesap-sil`).
- **61 Ülke & Gelişmiş Atlas:** Gerçek zamanlı güneş terminatörü (gece/gündüz çizgisi), kıta/`Keşfettiklerim` filtreleri ve **Rastgele ülke** ışınlanması.
- **4 Sekmeli Stüdyo Arayüzü:** `Keşfet`, `Atlas`, `Dil Stüdyosu`, `Meydan Okuma` (`Günlük Av`, `Pratik`, `Sıralama`).
- **Kesintisiz Arka Plan Ses:** `audio_service` + kilit ekranı/bildirim kontrolleri, `MiniPlayerBar` ve kademeli ses kısan uyku zamanlayıcısı.
- **Oyunlaştırma & Pasaport:** 6 kademeli kaşif rütbesi, 8 rozet, 6 kıta kırılımı ve spoiler içermeyen Günlük Av paylaşım kartı.
- **Kararlılık & Tema:** Firebase Crashlytics entegrasyonu, `Sistem` / `Koyu` / `Açık` tema desteği ve Node 24 yerel GitHub Actions iş akışları.

## [2.0.0] — 2026-11-29
### İlk 2.0 Sürümü
- Google ile Firebase Authentication girişi, Günlük Av, Klasik/Harita/Sonsuz pratik modları, 10 dilli Dil Atölyesi ve koyu radyo stüdyo tasarımı.
