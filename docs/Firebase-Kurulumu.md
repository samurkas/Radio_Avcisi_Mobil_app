# Radyo Avcısı · Firebase ve Android İmza Kurulumu

**Radyo Avcısı** `v2.2+` mimarisinde sorumluluklar şu şekilde ayrılır:

| Katman | Servis / Değer | Açıklama |
| --- | --- | --- |
| Android paket adı | `com.radyoavcisi.radyo_avcisi` | Mevcut kullanıcı verileri ve Play kimliği korunur |
| Android yapılandırma dosyası | `android/app/google-services.json` | Git dışı (`RADIO_GOOGLE_SERVICES_JSON` secret) |
| Oturum açma | Firebase Authentication (Google) | Yalnızca Android üzerinde kullanılır; Web misafir/önizleme modunda açılır |
| Çökme izleme | Firebase Crashlytics | Android'de yakalanmayan hataları raporlar |
| Arka plan API & Veritabanı | **Cloudflare Workers + D1** (`worker/`) | Günlük Av, sıralama, kullanıcı adları, favoriler, pasaport, Trackbook, geri bildirim ve yasal sayfalar |
| Canlı radyo dizini | Radio Browser API | İstemci & Worker önbellekli (`User-Agent: RadyoAvcisi/2.2`) |
| Hesap zamanı | `Europe/Istanbul` | Yeni gün 00.00, yeni hafta pazartesi, yeni ay ayın ilk günü |

> Sunucu, veritabanı (D1 geçişleri `0001`–`0004`) ve yasal sayfaların dağıtımı için [Cloudflare Workers & D1 kurulum rehberine](Cloudflare-Kurulumu.md) bak. (Eski Firestore / Cloud Functions yapısı `v2.1` ile kaldırılmıştır.)

## 1. Geliştirme ortamı

- Flutter `3.50.x`, Dart `3.12+` (`3.14`), tam JDK 21 ve Node.js `22+` (Worker dağıtımı için `24`).
- Android SDK `36` ve Command-line Tools.
- Kurulumları kontrol etmek için `flutter doctor -v`, `java -version` ve `node -v` çalıştır.

## 2. Firebase projesini ve Android kaydını yapılandır

1. [Firebase Console](https://console.firebase.google.com/) üzerinde **Radyo Avcısı** projesini aç veya oluştur.
2. **Proje ayarları → Genel → Uygulamalarınız → Android** altında paket adını tam olarak `com.radyoavcisi.radyo_avcisi` olarak ekle.
3. Yerel derlemede kullanılacak imzanın SHA-1 ve SHA-256 parmak izlerini al:
   ```powershell
   flutter pub get
   cd android
   .\gradlew.bat signingReport
   cd ..
   ```
   Hazır bir APK dosyasının imzasını kontrol etmek için:
   ```bash
   apksigner verify --print-certs Radyo-Avcisi-v2.2.1.apk
   ```
4. **Firebase → Proje ayarları → Android → Parmak izi ekle** bölümüne SHA-1 ve SHA-256 değerlerini kaydet. Google Play üzerinden dağıtım yapıldığında Play Console **App Signing** sertifika parmak izlerini de ekle.
5. **Authentication → Oturum açma yöntemi → Google** sağlayıcısını etkinleştir ve destek e-postasını kaydet.
6. **Crashlytics** bölümünü etkinleştir.
7. Güncel `google-services.json` dosyasını indir ve `android/app/google-services.json` konumuna koy (`oauth_client` içinde `client_type: 3` Web OAuth kaydının bulunduğundan emin ol). Bu dosya `.gitignore` içindedir; asla depoya ekleme.

[Firebase Android kurulumu](https://firebase.google.com/docs/android/setup) · [Google ile Android oturumu](https://firebase.google.com/docs/auth/android/google-signin)

## 3. Kalıcı Android imzası (`android/key.properties`)

Mevcut kurulu uygulamanın üzerine sorunsuz güncelleme yapılabilmesi için aynı imza anahtarı kullanılmalıdır. Gradle, varsa `android/key.properties` dosyasını otomatik okur (bu dosya Git dışındadır):

```properties
storeFile=C:/AndroidAnahtarlari/radyo-yukleme.jks
storePassword=YEREL_DEGER
keyAlias=ANAHTAR_TAKMA_ADI
keyPassword=YEREL_DEGER
```

## 4. GitHub Actions ile otomatik derleme ve yayınlama

Depo **Settings → Secrets and variables → Actions** altında gereken değerler:

- **Secrets:**
  - `RADIO_GOOGLE_SERVICES_JSON`: `google-services.json` dosyasının tam içeriği
  - `RADIO_KEYSTORE_BASE64`: Kalıcı `.jks` anahtarının Base64 metni
  - `RADIO_KEYSTORE_PASSWORD`: Keystore parolası
  - `CLOUDFLARE_API_TOKEN`: Cloudflare Workers & D1 dağıtım belirteci
- **Variables:**
  - `RADIO_WORKER_URL`: Canlı Worker adresi (`https://...workers.dev`)
  - `CLOUDFLARE_ACCOUNT_ID`: Cloudflare hesap kimliği

İş akışları:
- **`Radyo Avcısı Android`** (`.github/workflows/build_apk.yml`): Her PR ve `main` push'unda test eder, `main`'de imzalı APK, obfuscated Play AAB ve debug sembollerini artifact olarak yükler.
- **`Radyo Avcısı Release`** (`.github/workflows/release.yml`): `v*` etiketi (veya manuel `workflow_dispatch`) ile imzalı `Radyo-Avcisi-<tag>.apk`, `.aab`, `-symbols.zip` ve `checksums-sha256.txt` dosyalarını doğrudan **GitHub Releases** sayfasında yayımlar.
- **`Radyo Avcısı Web (GitHub Pages)`** (`.github/workflows/web_pages.yml`): Tarayıcı önizlemesini `https://samurkas.github.io/Radio_Avcisi_Mobil_app/` adresine yayımlar.
- **`Radyo Avcısı Cloudflare`** (`.github/workflows/cloudflare.yml`): D1 geçişlerini uygular ve Worker'ı yayımlar.

## 5. Sık karşılaşılan sorunlar

| Durum | İlk kontrol |
| --- | --- |
| Telefonda **"Uygulama yüklenmedi"** hatası | Eski farklı imzalı sürümü (ör. yerel debug derlemesi) kaldır; APK'yı doğrudan bulut uygulaması içinden değil *İndirilenler* klasöründen kur; Play Protect / Otomatik Engelleyici ve boş depolama alanını kontrol et. |
| Açılışta yalnızca **"Uygulamayı keşfet"** görünüyor | Kurulu pakette `google-services.json` bulunamadı veya Web önizleme modundasın. |
| Hesap listesi açılıyor, seçimden sonra kapanıyor | APK SHA-1 imzası Firebase Android kaydıyla eşleşmiyor olabilir; JSON içindeki `client_type: 3` kaydını doğrula. |
| Giriş açık, **"Yarışma servisine ulaşılamadı"** | `RADIO_WORKER_URL` değişkenini ve Worker dağıtım durumunu kontrol et. |
| Web önizlemede bazı radyolar açılmıyor | Tarayıcı CORS kısıtı nedeniyle bazı yayıncılar yalnızca Android uygulamasında doğrudan çalınır. |
