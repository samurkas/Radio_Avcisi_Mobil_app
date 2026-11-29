# Radyo Avcısı 2.0 · Firebase kurulumu

İlk hedef, telefonda **Google ile devam et** düğmesini görüp bir hesapla beş turluk seriyi tamamlamak ve puanı üç listede görmek. Bu dalda Android paketi, Firestore kuralları ve iki sunucu fonksiyonu hazır. Kurulumu Radyo Avcısı için oluşturacağın Firebase projesinde yap.

| Projedeki değer | Karşılığı |
| --- | --- |
| Android paket adı | `com.radyoavcisi.radyo_avcisi` |
| Android yapılandırma dosyası | `android/app/google-services.json` |
| Veritabanı | Cloud Firestore, `(default)` |
| Oturum | Firebase Authentication, Google |
| Sunucu | Cloud Functions, `europe-west1`, Node.js 22 |
| Sunucu fonksiyonları | `radioDaily`, `radioBoard` |
| Hesap zamanı | Europe/Istanbul. Yeni gün 00.00, yeni hafta pazartesi, yeni ay ayın ilk günü. |

## 1. Android projesini aç

Bu değişikliklerin bulunduğu GitHub dalını indir. Windows’ta ZIP’i çıkart ve PowerShell’i içinde `pubspec.yaml` ile `firebase.json` bulunan klasörde aç. Android Studio’nun SDK Manager’ından Android SDK 36 ve Android SDK Command-line Tools’u kur. Flutter 3.50.1, tam JDK 21 ile Node.js 22 kullan. `flutter doctor -v`, `java -version` ve `node -v` ile kurulumları kontrol et. Android klasörü bu sürüme dahil. `flutter doctor -v` farklı bir Java sürümü gösteriyorsa PowerShell’de `$env:JAVA_HOME` değerini JDK 21 kurulumuna ayarla ve `flutter config --jdk-dir="$env:JAVA_HOME"` çalıştır.

## 2. Firebase projesini ve Android uygulamasını oluştur

1. [Firebase Console](https://console.firebase.google.com/) → **Proje oluştur**. Görünen adı **Radyo Avcısı** yaz. Konsolun verdiği benzersiz **Proje Kimliği** değerini kopyala. Aşağıdaki komutlarda `PROJE_KIMLIGIN` yerine bu değeri yaz. Analytics isteğe bağlı.
2. Proje genel bakışında **Uygulama ekle → Android**. Paket adına tam olarak `com.radyoavcisi.radyo_avcisi` yaz. Takma ad olarak **Radyo Avcısı Android** girebilirsin.
3. Önce yerel imzayı bul. PowerShell’de proje kökünden aşağıdakileri çalıştır. `debug` varyantının **SHA1** ve **SHA-256** değerlerini kopyala. Yerel release derlemesi özel imza ayarlanana kadar bu makinenin debug anahtarını kullanır.

   ```powershell
   flutter pub get
   cd android
   .\gradlew.bat signingReport
   cd ..
   ```

4. **Firebase → ⚙ Proje ayarları → Genel → Uygulamalarınız → Radyo Avcısı → Parmak izi ekle**. SHA-1 ve SHA-256’yı ayrı ayrı kaydet. Play üzerinden dağıttığında **Play Console → Uygulama imzalama → Uygulama imzalama anahtarı sertifikası** altındaki SHA-1 ve SHA-256’yı da bu Android kaydına ekle. Farklı yükleme kaynakları farklı imzalar kullanabilir. Elle kurulan bir APK’nın imzasını Android SDK’daki `apksigner verify --print-certs DOSYA.apk` komutuyla görebilirsin.

## 3. Google girişini etkinleştir ve dosyayı indir

1. **Authentication → Başlayın → Oturum açma yöntemi → Google**. Etkinleştir, proje destek e-postanı seç ve **Kaydet**.
2. **Proje ayarları → Genel → Uygulamalarınız → Android → google-services.json** bağlantısından güncel dosyayı indir. Windows dosya adına `(1)` eklediyse düzelt. Dosyayı `android/app/google-services.json` konumuna koy.
3. Uygulama Gradle üzerinden bu dosyayı algılar. Web OAuth istemci kimliği JSON’daki `oauth_client` bölümündeki `client_type: 3` kaydından gelir. O kayıt eksikse önce Google sağlayıcısının etkin olduğuna bakıp dosyayı yeniden indir. Kullanıcı telefona kod girmez.
4. Bu dosya mobil istemci yapılandırmasıdır. Yönetici erişimi sağlayan **hizmet hesabı özel anahtarını** indirmene gerek yoktur. Repodaki `.gitignore` Android yapılandırmasını ve imzalama anahtarlarını hariç tutar.

[Firebase Android kurulumu](https://firebase.google.com/docs/android/setup) · [Google ile Android oturumu](https://firebase.google.com/docs/auth/android/google-signin) · [Flutter Android yapılandırması](https://pub.dev/packages/google_sign_in_android)

## 4. Veritabanını ve sunucuyu aç

1. **Firestore Database → Veritabanı oluştur**. Standart sürümü, `(default)` veritabanını ve üretim modunu seç. Yeni proje için fonksiyonlara yakın **europe-west1** bölgesini seçebilirsin. Koleksiyonları uygulama ilk kullanımda oluşturur.
2. Bu sürüm puanı sunucuda hesapladığı için Cloud Functions’ın canlı dağıtımı **Blaze** planını ve bağlı bir faturalandırma hesabını gerektirir. Firebase’in sol altındaki plan düğmesinden fiyatları inceleyip geçişi kendi hesabında onayla. Kullanım faturalandırılabilir. Emülatörle yerel geliştirme bu geçişi gerektirmez. [Firebase Functions dağıtımı ve plan gereksinimi](https://firebase.google.com/docs/functions/get-started)
3. PowerShell’de proje kökünden şu komutları çalıştır. Açılan tarayıcıda projeyi oluşturan hesapla giriş yap. Her dağıtımda proje kimliği açıkça belirtilir. Bu depodaki kuralları **Radyo Avcısı için ayrılmış projeye** dağıt. Kurallar mobil istemcilerin Firestore’a doğrudan erişimini kapatır.

   ```powershell
   npm install -g firebase-tools
   firebase login
   firebase projects:list
   npm ci --prefix functions
   firebase deploy --only "firestore:rules,firestore:indexes,functions" --project PROJE_KIMLIGIN
   ```

4. Komut başarıyla bittiğinde **Functions** ekranında `radioDaily` ve `radioBoard` görünür. İlk dağıtım birkaç dakika sürebilir. Paket kaynakları hazır olduğu için `firebase init` çalıştırman gerekmez.

## 5. Telefonuna kur ve doğrula

Geliştirici seçeneklerinde USB hata ayıklamayı aç, telefonu Windows’a bağla ve `flutter devices` ile göründüğünü kontrol et. Aynı klasörde aşağıdakileri çalıştır.

```powershell
flutter pub get
flutter run
```

- **İlk giriş**. Google düğmesine bas, hesabını seç. Firebase **Authentication → Users** listesinde hesabın görünmeli. Uygulamayı kapatıp açınca oturum devam eder. Sağ üstteki profil simgesinden çıkış yapabilirsin.
- **Tek günlük hak**. Günlük Av’da iki soruya yanıt ver, geri çık ve aynı hesaba yeniden gir. Sıradaki turdan devam etmelisin. Beşinci yanıttan sonra tekrar giriş aynı günün sonucunu açar. Tek hak, Google hesabına bağlıdır.
- **Sıralamalar**. Tamamlanan serinin puanı üç listede görünür. Haftalık ve aylık sütunlar ilgili dönemdeki tamamlanan günlük serilerin toplamıdır. Aynı hesaptaki eski yanıtı tekrar göndermek ikinci skor üretmez. Oyuncu tablosunda herkese açık takma ad kullanılır. E-posta ve profil fotoğrafı tabloya yazılmaz.
- **Dil Atölyesi**. Örneğin Almanca’yı seç. Liste o dili bildiren istasyonları gösterir ve konuşma/haber etiketli yayınları öne alır. Dil değiştiğinde önceki yayın kapanır. Bir istasyonun o anda çaldığı müzik veya konuşma canlı yayın akışına bağlıdır.
- **Rastgele**. Klasik, harita ve sonsuz modlarına buradan girilir. Serbest oyun günlük tabloya puan eklemez.

Google girişli telefona kurulabilir APK için `scripts\build_apk.bat` çalıştır. Çıktı `build/app/outputs/flutter-apk/app-release.apk` yolundadır. Üretim ayarlarının pakete girmesi için JSON’u ekledikten sonra yeniden derle. Kendi kalıcı yayın anahtarını ve Play App Signing’i kullanacaksan Android release imzalama ayarını dağıtımdan önce yapılandır. Kurulu uygulamanın üzerine güncellemede paket adı ve imza eşleşmelidir. [Android yayın imzası](https://developer.android.com/studio/publish/app-signing)

### Kalıcı imza kullanıyorsan

Mevcut uygulamanın güncellemesinde daha önce kullandığın yükleme anahtarını kullan. Gradle, varsa `android/key.properties` dosyasını otomatik okur. Aşağıdaki alanlara kendi yerel değerlerini yaz. Windows yolunda ileri eğik çizgi kullanabilirsin. Bu dosya ve anahtar Git kapsamı dışındadır.

```properties
storeFile=C:/AndroidAnahtarlari/radyo-yukleme.jks
storePassword=YEREL_DEGER
keyAlias=ANAHTAR_TAKMA_ADI
keyPassword=YEREL_DEGER
```

## GitHub Actions ile derliyorsan

Repo **Settings → Secrets and variables → Actions → New repository secret**. Adı `RADIO_GOOGLE_SERVICES_JSON` olsun. Değerine Android istemcisinin `google-services.json` dosyasının **tam metnini** yapıştır. Ana daldaki çalıştırma veya **Actions → Radyo Avcısı Android → Run workflow** seçilen daldaki kodu bu ayarla derler. PR inceleme derlemeleri önizleme üretir. Android kullanıcı girişini test etmek için sabit bir imza kullan. Geçici CI makinesinde üretilen debug sertifikası derlemeler arasında değişebilir. En kolay giriş testi kendi bilgisayarında imzasını Firebase’e eklediğin APK ile yapılır.

## Sorun olursa

| Gördüğün durum | İlk kontrol |
| --- | --- |
| Açılışta “Uygulamayı keşfet” yazıyor | Kurulu pakette Firebase başlatılamadı. JSON’un adını, klasörünü ve paket adını kontrol et, yeniden derle. |
| Hesap listesi açılıyor, seçimden sonra kapanıyor | O APK’nın imzası, Firebase Android kaydındaki SHA-1, Google sağlayıcısı ve JSON’daki Web OAuth kaydı. Play kurulumunda Play imzasını kontrol et. |
| Giriş açık, “Yarışma servisine ulaşılamadı” yazıyor | Seçilen Firebase proje kimliği, iki fonksiyonun dağıtım durumu ve `europe-west1` bölgesi. |
| Sıralama açılıyor ama boş | Aynı dönemde en az bir hesabın beş turun tümünü tamamlaması gerekir. |
| Bir istasyon çalmıyor | Ağ bağlantısını kontrol et. Günlük Av diğer adayları dener. Dil Atölyesi’nde aynı dilde başka kanal açabilirsin. |

## Kayıt düzeni ve testler

`radioDays/{gün}` beş ülkeyi ve seçenekleri tutar. `radioPlayers/{uid}/sessions/{gün}` hesaba ait tek denemedir. Beşinci yanıt, seri sayacı ve üç tablodaki puanlar bir Firestore işlemiyle kaydedilir. `radioBoards/{dönem}/entries` toplam puana göre sayfalanır. Yanıtta istemciden puan ya da süre kabul edilmez. Zamanı ve doğru ülkeyi sunucu doğrular. Her doğru cevap 600 puan getirir. Sunucun turu açmasından sonraki 4 saniye bağlantı payıdır, sonraki 20 saniye boyunca hız bonusu 400’den 0’a düşer. Yanlış cevap 0 puandır.

Flutter testlerini `flutter test`, saf sunucu testlerini `npm test --prefix functions` ile çalıştır. Firestore işlem ve yeniden gönderim testini de çalıştırmak için Java 21+ ve Firebase CLI ile proje kökünde şu komutu kullan. `demo-radio` yerel emülatör projesidir.

```powershell
firebase emulators:exec --only firestore --project demo-radio "npm test --prefix functions"
```
