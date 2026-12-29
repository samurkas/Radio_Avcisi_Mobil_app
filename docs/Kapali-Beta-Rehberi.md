# Zonara v2.1 — Google Play Kapalı Beta Rehberi

Bu rehber, **Zonara** (`com.radyoavcisi.radyo_avcisi`) sürüm `2.1.0+7` uygulamasını Google Play Console üzerinden kapalı beta testine çıkarmak için gereken mağaza metinlerini, veri güvenliği özetini, yasal bağlantıları ve 14 günlük test kontrol listesini içerir.

## 1. Mağaza Metinleri

- **Uygulama adı:** `Zonara: Canlı Dünya Radyosu`
- **Kısa açıklama (≤80 karakter):**
  `61 ülkeden canlı radyo keşfet, dil pratikleri yap ve ses pasaportunu doldur.` *(76 karakter)*
- **Uzun açıklama:**
  > **Dünyanın canlı sesine bağlan.**
  >
  > Zonara, 61 ülkeden doğrulanmış canlı radyo istasyonlarını tek bir modern stüdyoda birleştiren küresel ses keşif ve dil pratik uygulamasıdır.
  >
  > **Öne çıkan özellikler:**
  > - **Keşfet:** Ruh hâline göre seçilmiş küratörlü yayınlar ve tek dokunuşla *Sürpriz Frekans*.
  > - **Canlı Dünya Atlası:** Gerçek zamanlı gece/gündüz çizgisi, yerel saat gösterimi ve 61 ülke işaretiyle dünyayı harita üzerinden dinle.
  > - **Dil Stüdyosu:** İngilizce, Almanca, Fransızca, İspanyolca ve diğer hedef dillerde konuşma/haber, müzik ve favori filtreleriyle kulağını geliştir.
  > - **Meydan Okuma (Günlük Av, Pratik, Sıralama):** 20 saniye dinle, ülkeyi tahmin et, günlük seri kur ve beğendiğin istasyonu anında favorilerine ekle.
  > - **Dünya Ses Pasaportu & Rozetler:** Keşfettiğin her ülke pasaportuna damgalanır; 6 kıta kırılımı, 6 rütbe kademesi ve 8 rozetle ilerlemeni takip et.
  > - **Kesintisiz Arka Plan Ses & Uyku Zamanlayıcısı:** Bildirim çubuğu/kilit ekranı kontrolleri ve kademeli ses kısma.
  > - **Açık / Koyu / Sistem Teması:** Göz yormayan gece modu veya sıcak fildişi gündüz modu.
  >
  > Google hesabıyla giriş yapmadan misafir modunda tüm canlı radyoları dinleyebilir ve pratik yapabilirsin. Günlük Av sıralaması ve bulut favori senkronizasyonu için Google ile giriş yeterlidir.

- **Sürüm notları (`v2.1.0+7`):**
  - Zonara marka dönüşümü ve yenilenen 4 sekmeli arayüz (`Keşfet`, `Atlas`, `Dil Stüdyosu`, `Meydan Okuma`).
  - Canlı gece/gündüz çizgili Dünya Radyo Atlası ve **Rastgele ülke** ışınlanması.
  - Favoriler, dinleme geçmişi, Dünya Ses Pasaportu, kaşif rütbeleri ve 8 keşif rozeti.
  - Açık / Koyu / Sistem tema desteği ve uyku zamanlayıcısı.
  - Misafir modu, uygulama içi beta geri bildirim formu ve iki aşamalı hesap silme.

## 2. Herkese Açık Yasal Bağlantılar (Cloudflare Worker)

Worker adresi: `https://radyo-avcisi.ismailismailsamurkas.workers.dev`

| Amaç | URL |
| --- | --- |
| Gizlilik Politikası | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/gizlilik` |
| Kullanım Koşulları | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/kullanim-kosullari` |
| Hesap ve Veri Silme | `https://radyo-avcisi.ismailismailsamurkas.workers.dev/hesap-sil` |

## 3. Google Play Data Safety (Veri Güvenliği) Özeti

| Servis | Toplanan veri | Amaç | Şifreli aktarım | Silinebilir mi? |
| --- | --- | --- | --- | --- |
| Firebase Authentication | Google hesabı kimliği (UID), görünen ad, e-posta | Oturum açma ve sıralama hesabı | Evet (HTTPS/TLS) | Evet (uygulama içi & `/hesap-sil`) |
| Cloudflare Workers + D1 | Kullanıcı adı, Günlük Av skorları, favori istasyonlar, isteğe bağlı beta geri bildirimleri | Sıralama, bulut favori senkronizasyonu ve hata bildirimi | Evet (HTTPS/TLS) | Evet (`/radioAccount` `delete`) |
| Firebase Crashlytics | Çökme günlükleri ve cihaz/uygulama sürümü | Uygulama kararlılığı ve hata ayıklama | Evet (HTTPS/TLS) | Tanımlayıcı saklanmaz |
| Radio Browser / CARTO | Standart HTTP/harita istekleri (`User-Agent: Zonara/2.1`) | Canlı radyo dizini ve harita karoları | Evet (HTTPS) | Sunucuda kullanıcı hesabı yok |

- **Uygulama reklam içeriyor mu?** Hayır.
- **Veriler üçüncü taraflara satılıyor mu?** Hayır.
- **Hesap silme mekanizması:** Profil & Pasaport → *Hesabımı ve Verilerimi Sil* (iki aşamalı onay) ve web bağlantısı `/hesap-sil`.

## 4. 12+ Test Kullanıcısı / 14 Gün Koşulu (Kontrol Listesi)

Yeni bireysel Google Play geliştirici hesapları için üretim erişimi öncesinde:
- [ ] Play Console → *Kapalı test* kanalına **Zonara Android** koşusundan indirilen imzalı `radyo-avcisi-google-play/app-release.aab` dosyasını yükle (`v2.1.0`, kod `7`).
- [ ] `radyo-avcisi-symbols` klasöründeki debug sembollerini Play Console'a yükle (obfuscated crash raporlarını okunabilir kılar).
- [ ] En az **12 aktif test kullanıcısı** (öneri: 18–20 kişi) e-posta listesine ekle ve katılım bağlantısından uygulamayı **14 gün kesintisiz** yüklü tutmalarını sağla.
- [ ] Gizlilik, Kullanım Koşulları ve Hesap Silme URL'lerini *Uygulama içeriği* ekranlarına tanımla.

## 5. Beta Test Senaryoları (10 Adım)

1. **Misafir açılış:** Uygulamayı aç, *Giriş yapmadan keşfet* ile `Keşfet` ekranına geç.
2. **Sürpriz Frekans:** *Sürpriz Frekans* düğmesine bas, canlı yayının başladığını ve mini oynatıcının açıldığını doğrula.
3. **Arka plan ses & kilit ekranı:** Ekranı kilitle / başka uygulamaya geç; sesin ve bildirim kontrolünün devam ettiğini test et.
4. **Uyku zamanlayıcısı:** Mini oynatıcıya dokun, `15 dk` seçip seçili çipin ve geri sayımın göründüğünü doğrula.
5. **Canlı Dünya Atlası:** `Atlas` sekmesinde *Rastgele ülke* ve bir ülke işaretine dokun; yaklaşık yerel saat ve istasyonların listelendiğini doğrula.
6. **Dil Stüdyosu:** `Keşfet`'ten bir dil çipine dokun; `Konuşma / Haber`, `Müzik` ve `Favoriler` filtrelerini dene.
7. **Meydan Okuma → Pasaport köprüsü:** Pratik modda 1 tur oyna; sonuç kartında ve özet ekranında favori kalp düğmesinin çalıştığını ve doğru tahminin pasaport damgası eklediğini doğrula.
8. **Profil & Rozetler:** `Profil & Pasaport` ekranında rütbe etiketini, kıta kırılımını, 8 keşif rozetini ve son dinlenenleri kontrol et.
9. **Tema geçişi:** `Ayarlar` ekranında `Açık` → `Koyu` → `Sistem` geçişlerini yap ve uygulamayı kapatıp açarak kalıcılığını doğrula.
10. **Google girişi, Günlük Av ve geri bildirim:** Google ile giriş yap, Günlük Av sonucunu **Kopyala/Paylaş** ile dene ve `Ayarlar → Beta geri bildirimi gönder` üzerinden test mesajı yolla.
