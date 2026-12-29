# Radyo Avcısı

**Bir radyoyu sesiyle tanıyabilir misin?** Dünyanın farklı yerlerinden canlı yayınları dinle. Duyduğun dil, müzik ya da kısa bir anons hangi ülkede olduğunu ele verebilir.

![Radyo Avcısı’nın Günlük Av, Rastgele ve Dil Atölyesi ekranları](docs/radyo-studyosu.webp)

## Oyunu keşfet

| Bölüm | Nasıl çalışır? |
| --- | --- |
| **Günlük Av** | Her gün beş tur. Yayını 20 saniyeye kadar dinle ve ülkeyi seç. Doğru ve hızlı cevap daha çok puan getirir. Bir yayın açılmazsa turu sıfır puanla geçebilirsin. |
| **Rastgele** | Klasik, harita ve sonsuz modlarında istediğin kadar pratik yap. |
| **Dil Atölyesi** | Pratik yapmak istediğin dili seç ve o dilde yayın yapan istasyonları dinle. |
| **Sıralama** | Günlük, haftalık ve aylık puanlarını karşılaştır. Profilinden seçtiğin kullanıcı adı, daha önce kazandığın puanların yanında da görünür. |

## Uygulamayı dene

Android telefon için **radyo-avcisi-android** paketini son başarılı derlemenin **Artifacts** bölümünden indir. ZIP içindeki `app-release.apk` dosyasını telefonda aç. Google hesabınla giriş yaptığında günlük serine kaldığın turdan devam edebilirsin.

[Android derlemeleri](https://github.com/samurkas/Radio_Avcisi_Mobil_app/actions/workflows/build_apk.yml)

## Geliştiriciler için

Arayüz Flutter ve Dart ile yazıldı. Radio Browser istasyonları sağlar. Google ile oturumu Firebase Authentication doğrular; çökme günlükleri Firebase Crashlytics ile izlenir. Günlük turlar, kullanıcı adları, sıralamalar, 10 dakikalık istasyon önbelleği, hesap silme ve beta geri bildirimleri yalnızca **Cloudflare Workers + D1** üzerinde çalışır (`worker/`).

Herkese açık yasal sayfalar Worker üzerinden sunulur: `/gizlilik`, `/kullanim-kosullari` ve `/hesap-sil`.

Flutter 3.50.1 ile proje kökünde aşağıdaki komutları çalıştır. Hesaplı oyunu kendi ortamında denemek için önce Firebase ve Cloudflare yapılandırmasını tamamla, ardından son komuttaki adresi kendi Worker adresinle değiştir.

```bash
flutter pub get
flutter test
npm test --prefix worker
flutter run --dart-define=RADIO_WORKER_URL=https://WORKER-ADIN.workers.dev
```

[Firebase ve Android imzası](docs/Firebase-Kurulumu.md) · [Cloudflare ve D1 kurulumu](docs/Cloudflare-Kurulumu.md) · [DM Sans lisansı](assets/fonts/OFL.txt)
