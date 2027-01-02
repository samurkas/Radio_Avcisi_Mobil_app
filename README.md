<div align="center">

<img src="docs/images/banner.png" alt="Radyo Avcısı — Dünyanın canlı sesine bağlan" width="100%" />

<br /><br />

<p>
  <a href="https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/build_apk.yml"><img src="https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/build_apk.yml/badge.svg" alt="Radyo Avcısı Android CI" /></a>
  <a href="https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/cloudflare.yml"><img src="https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/cloudflare.yml/badge.svg" alt="Cloudflare Workers Deploy" /></a>
  <a href="https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/web_pages.yml"><img src="https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/web_pages.yml/badge.svg" alt="GitHub Pages Web Preview" /></a>
  <a href="https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases"><img src="https://img.shields.io/github/v/release/samurkas/Radio_Avcisi_Mobil_app?label=S%C3%BCr%C3%BCm&color=FFAB72" alt="Son Sürüm" /></a>
</p>

<p>
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50" />
  <img src="https://img.shields.io/badge/Backend-Cloudflare%20Workers%20%2B%20D1-F38020?logo=cloudflare&logoColor=white" alt="Cloudflare Workers + D1" />
  <img src="https://img.shields.io/badge/Kapsam-61%20%C3%9Clke-83D6AA" alt="61 Ülke" />
  <img src="https://img.shields.io/badge/Dil-TR%20%2F%20EN-9FD6BE" alt="Türkçe / English" />
  <img src="https://img.shields.io/badge/Platform-Android%20%26%20Web-162B26" alt="Android & Web" />
</p>

<h3>
  <a href="https://samurkas.github.io/Radio_Avcisi_Mobil_app/">🌐 Tarayıcıda Hemen Dene</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases">📦 Android APK İndir</a>
  &nbsp;·&nbsp;
  <a href="docs/Kapali-Beta-Rehberi.md">🛡️ Kapalı Beta Rehberi</a>
  &nbsp;·&nbsp;
  <a href="CHANGELOG.md">📜 Sürüm Notları</a>
</h3>

<p>
  <strong>Radyo Avcısı</strong>; 61 ülkeden doğrulanmış canlı dünya radyolarını gerçek zamanlı gece/gündüz haritasında keşfetmeni, dil stüdyosunda kulağını geliştirmeni, çalan şarkıları defterine kaydetmeni ve günlük meydan okumayla ülke damgaları toplamanı sağlayan modern bir mobil &amp; web uygulamasıdır.
</p>

<br />

<img src="docs/images/showcase-strip.png" alt="Radyo Avcısı uygulama vitrini — Keşfet, Atlas, Dil Stüdyosu ve Ses Pasaportu" width="100%" />

</div>

---

## English

**Radyo Avcısı** (Radio Hunter) is a Flutter app for Android and the web that lets you listen to live radio from 61 countries. Turkish and English interface.

- **Discover:** stations grouped by the local time of day, favourites, and a surprise button
- **Atlas:** a world map with a live day and night line that follows the sun
- **Daily hunt:** hear a live station and guess its country, five countries a day, with a leaderboard
- **Language studio:** live talk and music radio in 10 languages, with background playback
- **Sound passport:** country stamps, badges and a notebook of the songs you caught

**Try it:** [web preview](https://samurkas.github.io/Radio_Avcisi_Mobil_app/) or the [Android APK](https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases). Some stations may not play in the browser preview.

**Built with:** Flutter and Dart, a Cloudflare Workers and D1 backend, Firebase Authentication and Crashlytics, GitHub Actions for tests and releases. **Status:** v2.2.1, getting ready for a closed beta on Google Play.

Setup commands are in the developer section near the end of this page.

---

## ✨ Öne Çıkan Özellikler

| Bölüm | Neler sunuyor? |
| --- | --- |
| **Keşfet** | Güneşi takip eden canlı zaman dilimi filtreleri (`Sabah`, `Gündüz`, `Altın Saat`, `Gece`), yaklaşık yerel saat rozeti, tek dokunuşla **Sürpriz Frekans**, hızlı dil çipleri, favoriler ve son dinlenenler. |
| **Canlı Dünya Atlası** | Harici API gerektirmeyen gerçek zamanlı güneş terminatörü (gece/gündüz çizgisi), **OpenStreetMap** tabanlı koyu/açık harita, 61 ülke işareti, kıta/`Keşfettiklerim` filtreleri ve **Rastgele ülke** ışınlanması. |
| **Dil Stüdyosu** | 10 hedef dilde (`EN`, `DE`, `FR`, `ES`, `IT`, `PT`, `JA`, `KO`, `AR`, `TR`) konuşma/haber, müzik ve favori filtreleriyle arka planda kesintisiz canlı dinleme. |
| **Meydan Okuma** | **Günlük Av** (her gün 5 ülke), **Pratik** (`Klasik`, `Harita`, `Sonsuz`) ve **Sıralama** tek çatı altında; açıklanan istasyonu tek dokunuşla favorileme/dinleme ve spoiler içermeyen paylaşım kartı. |
| **Dünya Ses Pasaportu & Trackbook** | Bulut senkronizasyonlu pasaport damgaları, 6 kıta kırılımı, 6 kaşif rütbesi (`Frekans Çırağı` → `Dünya Elçisi`), 8 rozet, canlı ICY parça başlığını **Yakalanan Şarkılar (Trackbook)** defterine kaydetme ve YouTube Music / Spotify araması. |
| **Ayarlar, Tema & Dil** | `Sistem` / `Koyu` / `Açık` tema ve anlık `Sistem` / `Türkçe` / `English` dil geçişi, kademeli ses kısan uyku zamanlayıcısı, arka plan bildirim kontrolleri (`audio_service`), beta geri bildirimi ve iki aşamalı hesap silme. |

---

## 📱 Ekran Görüntüleri

<table align="center">
  <tr>
    <td align="center" width="33%">
      <img src="docs/images/screen-welcome.png" alt="Karşılama Ekranı" width="230" /><br />
      <sub><strong>Karşılama &amp; Misafir Girişi</strong><br />Kısa dalga stüdyo kimliği</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/images/screen-discover.png" alt="Keşfet (Koyu Tema)" width="230" /><br />
      <sub><strong>Keşfet (Koyu Tema)</strong><br />Güneşi takip eden akış</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/images/screen-discover-light.png" alt="Keşfet (Açık Tema)" width="230" /><br />
      <sub><strong>Keşfet (Açık Tema)</strong><br />Sıcak fildişi gündüz görünümü</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/images/screen-atlas.png" alt="Canlı Dünya Atlası" width="230" /><br />
      <sub><strong>Canlı Dünya Atlası</strong><br />Gece/gündüz çizgisi · 61 ülke</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/images/screen-challenge.png" alt="Meydan Okuma" width="230" /><br />
      <sub><strong>Meydan Okuma</strong><br />Günlük Av · Pratik · Sıralama</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/images/screen-passport.png" alt="Profil ve Dünya Ses Pasaportu" width="230" /><br />
      <sub><strong>Ses Pasaportu &amp; Rozetler</strong><br />Kıta kırılımı &amp; Trackbook</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/images/screen-language.png" alt="Dil Stüdyosu" width="230" /><br />
      <sub><strong>Dil Stüdyosu</strong><br />10 dilde canlı pratik</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/images/screen-settings-light.png" alt="Ayarlar (Açık Tema)" width="230" /><br />
      <sub><strong>Ayarlar (Açık Tema)</strong><br />Tema, TR/EN dil ve yasal bağlantılar</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/radyo-studyosu.webp" alt="Koyu / Açık Tema ve Meydan Okuma Özeti" width="230" /><br />
      <sub><strong>Hızlı Bakış</strong><br />Koyu &amp; Açık tema karşılaştırması</sub>
    </td>
  </tr>
</table>

---

## 🏗️ Sistem Mimarisi

```mermaid
flowchart LR
  App["Flutter Uygulaması<br/>(Android &amp; Web)"]
  RB["Radio Browser API<br/>(Canlı İstasyon Dizini)"]
  OSM["OpenStreetMap<br/>(Harita Karoları)"]
  FB["Firebase<br/>(Google Auth &amp; Crashlytics)"]
  Worker["Cloudflare Workers<br/>(API &amp; Yasal Sayfalar)"]
  D1[("Cloudflare D1<br/>(SQLite · 0001–0004)")]

  App -->|"Canlı yayın &amp; DNS keşfi"| RB
  App -->|"Atlas &amp; harita karoları"| OSM
  App -->|"Oturum &amp; çökme raporu (Android)"| FB
  App -->|"HTTPS + Firebase JWT"| Worker
  Worker -->|"JWT doğrulama"| FB
  Worker -->|"10 dk önbellek"| RB
  Worker --> D1
```

- **İstemci:** Flutter `3.50` / Dart (`com.radyoavcisi.radyo_avcisi`), `just_audio` + `audio_service`, `flutter_map`, sıfır bağımlılıklı `TR / EN` yerelleştirme ve `Koyu / Açık / Sistem` tema motoru.
- **Sunucu (`worker/`):** Cloudflare Workers + D1 (`0001_league.sql` – `0004_passport_and_tracks.sql`); `/radioDaily`, `/radioBoard`, `/radioUsername`, `/radioAccount`, `/radioFeedback`, `/radioFavorites`, `/radioPassport`, `/radioTracks` uçları ve `/gizlilik`, `/kullanim-kosullari`, `/hesap-sil` yasal sayfaları.
- **Kimlik & Gözlemlenebilirlik:** Firebase Authentication (Google Sign-In) ve Android Crashlytics.

---

## 📥 İndir ve Dene

- **Doğrudan Android APK (1-tıkla indirme):** [GitHub Releases](https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases) sayfasından en güncel `Radyo-Avcisi-v*.apk` dosyasını indirip Android cihazına kurabilirsin.
- **Google Play AAB ve Semboller:** Her sürüm etiketi (`v*`) otomatik olarak `Radyo-Avcisi-v*.aab`, `-symbols.zip` ve `checksums-sha256.txt` dosyalarını Releases altına yükler. Ayrıca son derlemeler [Radyo Avcısı Android Actions](https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/build_apk.yml) sayfasındadır.
- **Tarayıcıda Canlı Önizleme (GitHub Pages):** https://samurkas.github.io/Radio_Avcisi_Mobil_app/

> **Web önizleme notu:** Tarayıcı CORS politikaları nedeniyle bazı radyo akışları ve ICY şarkı adları Android'deki gibi doğrudan açılmayabilir. Web sürümünde Firebase/Crashlytics ve arka plan bildirim servisi (`audio_service`) devre dışı bırakılır; uygulama **Misafir / Önizleme** modunda çalışır.

---

## 🛠️ Geliştirici Kurulumu ve Testler

```bash
# Bağımlılıkları yükle
flutter pub get
npm ci --prefix worker

# Statik analiz ve testler
flutter analyze --no-fatal-infos
flutter test
npm test --prefix worker

# Yerelde çalıştır (Android / Chrome)
flutter run --dart-define=RADIO_WORKER_URL=https://WORKER-ADIN.workers.dev
flutter run -d chrome --dart-define=RADIO_WORKER_URL=https://WORKER-ADIN.workers.dev
```

---

## 🗺️ Yol Haritası

- [x] **Sprint 1 — Altyapı:** Cloudflare Workers + D1 geçişi, 61 ülke kataloğu, Crashlytics, misafir modu ve yasal sayfalar.
- [x] **Sprint 2 — Ürün Deneyimi:** 4 sekmeli stüdyo (`Keşfet`, `Atlas`, `Diller`, `Yarışma`), arka plan ses ve açık/koyu tema.
- [x] **Sprint 3 — Cila & Beta:** 6 kaşif rütbesi, 8 rozet, Sürpriz Frekans, Rastgele ülke ve Node 24 CI iş akışları.
- [x] **Sprint 4 — Yaşayan Dünya & Web:** Güneşi takip eden akış, bulut pasaport & Trackbook senkronizasyonu, canlı TR/EN dil desteği ve Flutter Web önizlemesi.
- [x] **v2.2.1 — Marka & GitHub Vitrini:** **Radyo Avcısı** marka bütünlüğü, OpenStreetMap koyu stüdyo haritası, otomatik GitHub Release yayını ve kapsamlı dokümantasyon.
- [x] **v2.2.2 — UI, Tipografi, İkon & Yerelleştirme Cilası:** 5 statik `DM Sans` ağırlığı, temizlenen uygulama & bildirim ikonları, tam Material 3 tema bütünlüğü, yakınlaştırmalı Atlas, eksiksiz TR/EN oyun yerelleştirmesi ve dar ekran taşma korumaları.
- [ ] **Sprint 5 — Kapalı Beta:** Google Play 12+ test kullanıcısı / 14 günlük kapalı beta geri bildirim döngüsü.
- [ ] **Sprint 6 — İleri Özellikler:** Çevrimdışı istasyon paketleri, dinleme istatistik kartları ve iOS hedefi değerlendirmesi.

---

## 📚 Belgeler & Yasal Bağlantılar

| Kategori | Bağlantı |
| --- | --- |
| Kurulum & Beta | [Firebase & Android İmza](docs/Firebase-Kurulumu.md) · [Cloudflare & D1 Kurulumu](docs/Cloudflare-Kurulumu.md) · [Kapalı Beta Rehberi](docs/Kapali-Beta-Rehberi.md) |
| Proje Bilgileri | [Sürüm Notları (CHANGELOG)](CHANGELOG.md) · [DM Sans Lisansı](assets/fonts/OFL.txt) |
| Yasal Sayfalar (Canlı) | [Gizlilik Politikası](https://radyo-avcisi.ismailismailsamurkas.workers.dev/gizlilik) · [Kullanım Koşulları](https://radyo-avcisi.ismailismailsamurkas.workers.dev/kullanim-kosullari) · [Hesap ve Veri Silme](https://radyo-avcisi.ismailismailsamurkas.workers.dev/hesap-sil) |

<div align="center">
  <sub>Canlı istasyon meta verileri <strong>Radio Browser</strong> açık dizininden, harita karoları <strong>© OpenStreetMap contributors</strong> üzerinden sağlanır.</sub>
</div>
