# Radyo Avcısı v2.2.1 — Google Play Kapalı Beta Rehberi

Bu rehber, **Radyo Avcısı** (`com.radyoavcisi.radyo_avcisi`) sürüm `2.2.1+9` uygulamasını Google Play Console üzerinden kapalı beta testine çıkarmak için gereken mağaza metinlerini, veri güvenliği özetini, yasal bağlantıları ve 14 günlük test kontrol listesini içerir.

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
  > - **Canlı Dünya Atlası:** Harici API gerektirmeyen gerçek zamanlı gece/gündüz çizgisi (güneş terminatörü), 61 ülke işareti ve **Rastgele ülke** ışınlanması.
  > - **Dil Stüdyosu:** İngilizce, Almanca, Fransızca, İspanyolca ve diğer hedef dillerde konuşma/haber, müzik ve favori filtreleriyle kulağını geliştir.
  > - **Meydan Okuma (Günlük Av, Pratik, Sıralama):** 20 saniye dinle, ülkeyi tahmin et, günlük seri kur, spoiler içermeyen paylaşım kartıyla sonucunu paylaş ve beğendiğin istasyonu anında favorilerine ekle.
  > - **Dünya Ses Pasaportu & Yakalanan Şarkılar (Trackbook):** Bulut senkronizasyonlu pasaport damgaları, 6 kıta kırılımı, 6 kaşif rütbesi, 8 rozet ve canlı ICY parça başlığını kaydedip YouTube Music / Spotify'da arama.
  > - **Kesintisiz Arka Plan Ses & Uyku Zamanlayıcısı:** Bildirim çubuğu/kilit ekranı kontrolleri ve kademeli ses kısma.
  > - **Açık / Koyu / Sistem Teması & Canlı TR / EN Dil Desteği:** Göz yormayan gece modu veya sıcak fildişi gündüz modu, anlık Türkçe ve İngilizce arayüz geçişi.
  >
  > Google hesabıyla giriş yapmadan misafir modunda tüm canlı radyoları dinleyebilir ve pratik yapabilirsin. Günlük Av sıralaması, bulut favoriler, pasaport ve şarkı defteri senkronizasyonu için Google ile giriş yeterlidir.

- **Sürüm notları (`v2.2.1+9`):**
  - Uygulama kimliği ve yasal sayfalar **Radyo Avcısı** adıyla güncellendi (`Radyo Ustası / Radio Master` rütbesi dahil).
  - Güneşi takip eden **Keşfet** akışı ve yerel saat rozetleri.
  - Bulut senkronizasyonlu **Dünya Ses Pasaportu** ve **Yakalanan Şarkılar (Trackbook)** defteri.
  - Canlı **Türkçe / English** dil seçici (`Sistem` / `TR` / `EN`) ve 8 yeni küresel yedek istasyon (`JP`, `KR`, `AU`, `BR`, `AR`, `MX`, `IT`, `GR`).
  - Kurulumsuz tarayıcı testi için **Flutter Web** önizlemesi: `https://samurkas.github.io/Radio_Avcisi_Mobil_app/`.

## 2. Herkese Açık Bağlantılar

| Amaç | URL |
| --- | --- |
| Canlı Web Önizleme | `https://samurkas.github.io/Radio_Avcisi_Mobil_app/` |
| Doğrudan APK & AAB (Releases) | `https://github.com/samurkas/Radio_Avcisi_Mobil_app/releases` |
| Gizlilik Politikası | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/gizlilik` |
| Kullanım Koşulları | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/kullanim-kosullari` |
| Hesap ve Veri Silme | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/hesap-sil` |

## 3. Google Play Data Safety (Veri Güvenliği) Özeti

| Servis | Toplanan veri | Amaç | Şifreli aktarım | Silinebilir mi? |
| --- | --- | --- | --- | --- |
| Firebase Authentication | Google hesabı kimliği (UID), görünen ad, e-posta | Oturum açma ve sıralama hesabı | Evet (HTTPS/TLS) | Evet (uygulama içi & `/hesap-sil`) |
| Cloudflare Workers + D1 | Kullanıcı adı, Günlük Av skorları, favoriler (`favorites`), pasaport damgaları (`passport_stamps`), yakalanan şarkılar (`saved_tracks`), isteğe bağlı beta geri bildirimleri | Sıralama, cihazlar arası senkronizasyon ve hata bildirimi | Evet (HTTPS/TLS) | Evet (`/radioAccount` `delete`) |
| Firebase Crashlytics | Çökme günlükleri ve cihaz/uygulama sürümü | Uygulama kararlılığı ve hata ayıklama | Evet (HTTPS/TLS) | Tanımlayıcı saklanmaz |
| Radio Browser / OpenStreetMap | Standart HTTP/harita istekleri (`User-Agent: RadyoAvcisi/2.2`) | Canlı radyo dizini ve harita karoları | Evet (HTTPS) | Sunucuda kullanıcı hesabı yok |

- **Uygulama reklam içeriyor mu?** Hayır.
- **Veriler üçüncü taraflara satılıyor mu?** Hayır.
- **Hesap silme mekanizması:** Profil & Pasaport → *Hesabımı ve Verilerimi Sil* (iki aşamalı onay) ve web bağlantısı `/hesap-sil`.

## 4. 12+ Test Kullanıcısı / 14 Gün Koşulu (Kontrol Listesi)

Yeni bireysel Google Play geliştirici hesapları için üretim erişimi öncesinde:
- [ ] Play Console → *Kapalı test* kanalına **GitHub Releases (`v2.2.1`)** veya **Radyo Avcısı Android** koşusundan indirilen imzalı `Radyo-Avcisi-v2.2.1.aab` dosyasını yükle (`v2.2.1`, kod `9`).
- [ ] `Radyo-Avcisi-v2.2.1-symbols.zip` içindeki debug sembollerini Play Console'a yükle (obfuscated crash raporlarını okunabilir kılar).
- [ ] En az **12 aktif test kullanıcısı** (öneri: 18–20 kişi) e-posta listesine ekle ve katılım bağlantısından uygulamayı **14 gün kesintisiz** yüklü tutmalarını sağla.
- [ ] Gizlilik, Kullanım Koşulları ve Hesap Silme URL'lerini *Uygulama içeriği* ekranlarına tanımla.

## 5. Beta Test Senaryoları (10 Adım)

1. **Misafir açılış:** Uygulamayı aç, *Giriş yapmadan keşfet* ile `Keşfet` ekranına geç.
2. **Güneşi takip eden akış & Sürpriz Frekans:** `Sabah` / `Gündüz` / `Altın Saat` / `Gece` filtrelerini değiştir, yerel saat rozetlerini incele ve *Sürpriz Frekans* ile canlı yayın aç.
3. **Arka plan ses & kilit ekranı:** Ekranı kilitle / başka uygulamaya geç; sesin ve bildirim kontrolünün devam ettiğini test et.
4. **Uyku zamanlayıcısı & Yakalanan Şarkılar:** Mini oynatıcıya dokun, `15 dk` seç ve ICY parça başlığı göründüğünde şarkıyı **Trackbook**'a kaydet.
5. **Canlı Dünya Atlası:** `Atlas` sekmesinde *Rastgele ülke* ve bir ülke işaretine dokun; gece/gündüz çizgisini, yaklaşık yerel saati ve istasyonları doğrula.
6. **Dil Stüdyosu:** `Keşfet`'ten bir dil çipine dokun; `Konuşma / Haber`, `Müzik` ve `Favoriler` filtrelerini dene.
7. **Meydan Okuma → Pasaport köprüsü:** Pratik modda 1 tur oyna; sonuç kartında favori kalp düğmesinin çalıştığını ve doğru tahminin pasaport damgası eklediğini doğrula.
8. **Profil, Pasaport & Trackbook:** `Profil & Pasaport` ekranında rütbe etiketini, kıta kırılımını, 8 keşif rozetini ve kaydedilen şarkıların YouTube Music / Spotify aramasını test et.
9. **Tema ve canlı TR/EN dil geçişi:** `Ayarlar` ekranında `Açık` → `Koyu` → `Sistem` tema ve `Türkçe` → `English` → `Sistem` dil geçişlerini dene; yeniden açılışta kalıcılığını doğrula.
10. **Google girişi, Günlük Av, web önizleme & geri bildirim:** Google ile giriş yap, Günlük Av sonucunu **Kopyala/Paylaş** ile dene, `Ayarlar → Beta geri bildirimi gönder` üzerinden test mesajı yolla ve ayrıca `https://samurkas.github.io/Radio_Avcisi_Mobil_app/` adresini kontrol et.
