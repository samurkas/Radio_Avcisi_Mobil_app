# Radyo Avcısı v2.2.2 — Google Play Kapalı Beta Rehberi

Bu rehber, **Radyo Avcısı** (`com.radyoavcisi.radyo_avcisi`) sürüm `2.2.2+10` uygulamasını Google Play Console üzerinden kapalı beta testine çıkarmak için gereken mağaza metinlerini, Play Store görsellerini, izin/veri güvenliği beyanlarını, Firebase App Signing adımını ve 14 günlük test kontrol listesini içerir.

## 1. Mağaza Metinleri

- **Uygulama adı:** `Radyo Avcısı: Canlı Dünya Radyosu`
- **Kısa açıklama (≤80 karakter):**
  `61 ülkeden canlı radyo keşfet, dil pratikleri yap ve ses pasaportunu doldur.` *(76 karakter)*
- **Uzun açıklama:**
  > **Dünyanın canlı sesine bağlan.**
  >
  > Radyo Avcısı, 61 ülkeden doğrulanmış canlı radyo istasyonlarını tek bir modern stüdyoda birleştiren küresel ses keşif, dil pratik ve günlük coğrafya uygulamasıdır.
  >
  > **Öne çıkan özellikler:**
  > - **Keşfet (Güneşi Takip Eden Akış):** `Sabah`, `Gündüz`, `Altın Saat` ve `Gece` canlı zaman dilimi filtreleri, yaklaşık yerel saat rozetleri ve tek dokunuşla *Sürpriz Frekans*.
  > - **Canlı Dünya Atlası:** Harici API gerektirmeyen gerçek zamanlı gece/gündüz çizgisi (güneş terminatörü), OpenStreetMap tabanlı koyu/açık harita, 61 ülke işareti ve **Rastgele ülke** ışınlanması.
  > - **Dil Stüdyosu:** İngilizce, Almanca, Fransızca, İspanyolca ve diğer 6 hedef dilde konuşma/haber, müzik ve favori filtreleriyle kulağını geliştir.
  > - **Meydan Okuma (Günlük Av, Pratik, Sıralama):** 20 saniye dinle, ülkeyi tahmin et, günlük seri kur, spoiler içermeyen paylaşım kartıyla sonucunu paylaş ve beğendiğin istasyonu anında favorilerine ekle.
  > - **Dünya Ses Pasaportu & Yakalanan Şarkılar (Trackbook):** Bulut senkronizasyonlu pasaport damgaları, 6 kıta kırılımı, 6 kaşif rütbesi, 8 rozet ve canlı ICY parça başlığını kaydedip YouTube Music / Spotify'da arama.
  > - **Kesintisiz Arka Plan Ses & Uyku Zamanlayıcısı:** Bildirim çubuğu/kilit ekranı kontrolleri ve kademeli ses kısma.
  > - **Açık / Koyu / Sistem Teması & Canlı TR / EN Dil Desteği:** Göz yormayan gece modu veya sıcak fildişi gündüz modu, anlık Türkçe ve İngilizce arayüz geçişi.
  >
  > Google hesabıyla giriş yapmadan misafir modunda tüm canlı radyoları dinleyebilir ve pratik yapabilirsin. Günlük Av sıralaması, bulut favoriler, pasaport ve şarkı defteri senkronizasyonu için Google ile giriş yeterlidir.

- **Sürüm notları (`v2.2.2+10`):**
  - Android için 5 statik `DM Sans` ağırlığıyla net tipografi ve Türkçe karakter iyileştirmeleri.
  - Yenilenen uygulama & tek renkli medya bildirim ikonu, rafine Material 3 bileşen temaları ve kırpılmayan alt gezinme çubuğu (`Keşfet · Atlas · Diller · Yarışma`).
  - Yakınlaştırma kontrollü Canlı Dünya Atlası, eksiksiz TR / EN oyun yerelleştirmesi ve dar ekran taşma düzeltmeleri.
  - Güneşi takip eden **Keşfet** akışı, bulut senkronizasyonlu **Dünya Ses Pasaportu** ve **Yakalanan Şarkılar (Trackbook)** defteri.

## 2. Google Play Store Görselleri (`docs/play-store/`)

Play Console'un en-boy oranı (`≤ 2:1`) ve opak ikon kurallarına birebir uyumlu olarak hazırlandı:

| Dosya | Boyut | Play Console Alanı |
| --- | --- | --- |
| `docs/play-store/icon-512x512.png` | `512 × 512` (opak RGB PNG) | Uygulama simgesi |
| `docs/play-store/feature-graphic-1024x500.png` | `1024 × 500` (opak RGB PNG) | Özellik grafiği (Feature Graphic) |
| `docs/play-store/01-kesfet.png` | `1080 × 1920` (`9:16`) | Telefon ekran görüntüsü 1 — Keşfet |
| `docs/play-store/02-atlas.png` | `1080 × 1920` (`9:16`) | Telefon ekran görüntüsü 2 — Canlı Atlas |
| `docs/play-store/03-dil-studyosu.png` | `1080 × 1920` (`9:16`) | Telefon ekran görüntüsü 3 — Dil Stüdyosu |
| `docs/play-store/04-meydan-okuma.png` | `1080 × 1920` (`9:16`) | Telefon ekran görüntüsü 4 — Meydan Okuma |
| `docs/play-store/05-pasaport.png` | `1080 × 1920` (`9:16`) | Telefon ekran görüntüsü 5 — Ses Pasaportu |
| `docs/play-store/06-acik-tema.png` | `1080 × 1920` (`9:16`) | Telefon ekran görüntüsü 6 — Açık Tema |

## 3. Herkese Açık Bağlantılar

| Amaç | URL |
| --- | --- |
| Doğrudan `.aab` İndirme (`v2.2.2`) | `https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases/download/v2.2.2/Radyo-Avcisi-v2.2.2.aab` |
| Tüm Sürüm Dosyaları (Releases) | `https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases/tag/v2.2.2` |
| Canlı Web Önizleme | `https://samurkas.github.io/Radio_Avcisi_Mobil_app/` |
| Gizlilik Politikası | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/gizlilik` |
| Kullanım Koşulları | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/kullanim-kosullari` |
| Hesap ve Veri Silme | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/hesap-sil` |

## 4. Hata Ayıklama Sembolleri (Önemli Bilgi)

- **Native debug symbols & ProGuard/R8 mapping:** `Radyo-Avcisi-v2.2.2.aab` paketinin **içinde zaten gömülüdür** (`BUNDLE-METADATA/com.android.tools.build.debugsymbols/` ve `proguard.map`). Play Console'a ayrıca native sembol ZIP'i yüklemene gerek yoktur.
- **`Radyo-Avcisi-v2.2.2-symbols.zip`:** Dart `--split-debug-info` sembolleridir; yalnızca `flutter symbolize` ile Firebase Crashlytics / Dart yığın izlerini okunabilir hâle getirmek için saklanır (Play Console'un *native debug symbols* alanına yüklenmez).

## 5. Ön Plan Hizmeti (`MEDIA_PLAYBACK`) Beyanı

Play Console → **Uygulama içeriği → Ön plan hizmeti izinleri** bölümünde **`Media playback` (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`)** seçildiğinde kullanabileceğin hazır metinler:

- **Türkçe:**
  > Radyo Avcısı, kullanıcıların canlı dünya radyo istasyonlarını ekran kapalıyken veya başka uygulamalar kullanırken kesintisiz dinleyebilmesi için medya oynatma ön plan hizmetini (`mediaPlayback`) kullanır. Yayın aktifken bildirim çubuğunda ve kilit ekranında duraklatma/durdurma kontrolleri gösterilir. Hizmet yalnızca kullanıcı bir istasyonu oynattığında başlar.
- **English (Play Console incelemesi için önerilir):**
  > Radyo Avcısı uses a media playback foreground service (`mediaPlayback`) so users can continuously listen to live world radio broadcasts while the screen is locked or using other apps. While streaming is active, a persistent notification with play/pause/stop controls is displayed. The service only starts when the user explicitly plays a radio station.

## 6. Google Play Data Safety (Veri Güvenliği) Özeti

| Servis | Toplanan veri | Amaç | Şifreli aktarım | Silinebilir mi? |
| --- | --- | --- | --- | --- |
| Firebase Authentication | Google hesabı kimliği (UID), görünen ad, e-posta | Oturum açma ve sıralama hesabı | Evet (HTTPS/TLS) | Evet (uygulama içi & `/hesap-sil`) |
| Cloudflare Workers + D1 | Kullanıcı adı, Günlük Av skorları, favoriler (`favorites`), pasaport damgaları (`passport_stamps`), yakalanan şarkılar (`saved_tracks`), isteğe bağlı beta geri bildirimleri | Sıralama, cihazlar arası senkronizasyon ve hata bildirimi | Evet (HTTPS/TLS) | Evet (`/radioAccount` `delete`) |
| Firebase Crashlytics | Çökme günlükleri ve cihaz/uygulama sürümü | Uygulama kararlılığı ve hata ayıklama | Evet (HTTPS/TLS) | Tanımlayıcı saklanmaz |
| Radio Browser / OpenStreetMap | Standart HTTP/harita istekleri (`User-Agent: RadyoAvcisi/2.2`) | Canlı radyo dizini ve harita karoları | Evet (HTTPS) | Sunucuda kullanıcı hesabı yok |

- **Uygulama reklam içeriyor mu?** Hayır.
- **Veriler üçüncü taraflara satılıyor mu?** Hayır.
- **Hesap silme mekanizması:** Profil & Pasaport → *Hesabımı ve Verilerimi Sil* (iki aşamalı onay) ve web bağlantısı `/hesap-sil`.

## 7. KRİTİK: Firebase Play App Signing SHA-1 / SHA-256

Google Play'den indirilen uygulamalar Play'in kendi **App Signing** sertifikasıyla yeniden imzalanır. Bu adım atlanırsa test kullanıcılarında **Google ile devam et** çalışmaz:

1. Play Console → **Kurulum (Setup) → Uygulama imzalama (App signing)** ekranını aç.
2. **Uygulama imzalama anahtarı sertifikası** altındaki **SHA-1** ve **SHA-256** parmak izlerini kopyala *(Yükleme anahtarınınkiler değil!)*.
3. [Firebase Console](https://console.firebase.google.com/) → **Proje ayarları → Genel → Android (`com.radyoavcisi.radyo_avcisi`) → Parmak izi ekle** bölümüne ikisini de yapıştırıp kaydet.

## 8. 12+ Test Kullanıcısı / 14 Gün Kontrol Listesi

- [ ] Play Console → **Test ve sürüm → Test → Kapalı test** kanalına `Radyo-Avcisi-v2.2.2.aab` dosyasını yükle (`v2.2.2`, kod `10`).
- [ ] **Uygulama içeriği** adımlarını tamamla: Gizlilik Politikası, Kullanım Koşulları, Hesap Silme URL, Data Safety, Reklam yok, İçerik derecelendirmesi (IARC), Hedef kitle (13+), `MEDIA_PLAYBACK` ön plan hizmeti beyanı.
- [ ] **Mağaza girişi** ekranına `docs/play-store/` içindeki ikon, özellik grafiği ve 6 ekran görüntüsünü yükle.
- [ ] Play App Signing **SHA-1** & **SHA-256** parmak izlerini Firebase Console'a ekle.
- [ ] Test kullanıcılarının e-posta adreslerini (öneri: 15–20 kişi) **Test kullanıcıları** listesine ekle ve değişiklikleri incelemeye gönder.
- [ ] İnceleme onaylandığında **Katılım bağlantısını (Web / Android linki)** test kullanıcılarına gönder ve **14 gün kesintisiz** yüklü kalmasını takip et.

### Hazır Test Kullanıcısı Davet Mesajı (WhatsApp / E-posta)

> Selam! **Radyo Avcısı** uygulamam Google Play kapalı beta testine açıldı. 61 ülkeden canlı dünya radyoları, gece/gündüz haritası, dil stüdyosu ve günlük ülke tahmin oyunu var.
>
> Katılmak için:
> 1. Bu bağlantıyı Google Play hesabınla aç ve **Test kullanıcısı ol**'a bas: `[PLAY_TEST_LINK]`
> 2. **Radyo Avcısı**'nı Play Store'dan yükle (Google hesabınla veya misafir olarak deneyebilirsin).
> 3. Play Store kuralı gereği **14 gün boyunca** telefondan silmemen yeterli.
> 4. Gördüğün hataları veya önerilerini uygulama içindeki **Ayarlar → Beta geri bildirimi gönder** bölümünden ya da bana yazabilirsin. Çok teşekkürler!

## 9. Beta Test Senaryoları (10 Adım)

1. **Misafir açılış:** Uygulamayı aç, *Giriş yapmadan keşfet* ile `Keşfet` ekranına geç.
2. **Güneşi takip eden akış & Sürpriz Frekans:** `Sabah` / `Gündüz` / `Altın Saat` / `Gece` filtrelerini değiştir, yerel saat rozetlerini incele ve *Sürpriz Frekans* ile canlı yayın aç.
3. **Arka plan ses & kilit ekranı:** Ekranı kilitle / başka uygulamaya geç; sesin ve bildirim kontrolünün devam ettiğini test et.
4. **Uyku zamanlayıcısı & Yakalanan Şarkılar:** Mini oynatıcıya dokun, `15 dk` seç ve ICY parça başlığı göründüğünde şarkıyı **Trackbook**'a kaydet.
5. **Canlı Dünya Atlası:** `Atlas` sekmesinde *Rastgele ülke* ve bir ülke işaretine dokun; gece/gündüz çizgisini, yaklaşık yerel saati ve istasyonları doğrula.
6. **Dil Stüdyosu:** `Keşfet`'ten bir dil çipine dokun; `Konuşma / Haber`, `Müzik` ve `Favoriler` filtrelerini dene.
7. **Meydan Okuma → Pasaport köprüsü:** Pratik modda 1 tur oyna; sonuç kartında favori kalp düğmesinin çalıştığını ve doğru tahminin pasaport damgası eklediğini doğrula.
8. **Profil, Pasaport & Trackbook:** `Profil & Pasaport` ekranında rütbe etiketini, kıta kırılımını, 8 keşif rozetini ve kaydedilen şarkıların YouTube Music / Spotify aramasını test et.
9. **Tema ve canlı TR/EN dil geçişi:** `Ayarlar` ekranında `Açık` → `Koyu` → `Sistem` tema ve `Türkçe` → `English` → `Sistem` dil geçişlerini dene; yeniden açılışta kalıcılığını doğrula.
10. **Google girişi, Günlük Av & geri bildirim:** Google ile giriş yap, Günlük Av sonucunu **Kopyala/Paylaş** ile dene ve `Ayarlar → Beta geri bildirimi gönder` üzerinden test mesajı yolla.
