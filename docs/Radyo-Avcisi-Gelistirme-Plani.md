# Radyo Avcısı · Yapay zekâya verilecek geliştirme görevi

Bu dosyayı uygulama talimatı olarak kullan. `samurkas/Radio_Avcisi_Mobil_app` deposundaki Flutter uygulamasını geliştir. Önce güncel dalı, README’yi, pubspec’i, Android üretim betiklerini ve testleri oku. Çalışan kayıt biçimlerini, Android paket kimliğini ve mevcut oyun modlarını koru. İstenen değişiklikleri ayrı dalda uygula. Sadece öneri verip durma. Derleyebildiğin ve test edebildiğin sürümü, çalıştırdığın kontrolleri ve kalan somut engelleri teslim et.

## 1. Bir oyuncunun ilk turunu tasarla

Oyuncu ana ekrandan Klasik Mod’u seçer. Kısa bir frekans arama animasyonu görür. Yayın hazır olunca 20 saniyelik dinleme süresi başlar. Oyuncu müzik, aksan veya spikerden hareketle dört Türkçe ülke adı arasından tahmin yapar. Cevap verene kadar istasyon adı, bayrak, yayın adresi, yayın başlığı ve haritadaki gerçek nokta gizli kalır. İpucu düğmesi varsa puan bedelini göster. Tahmin sonrası ülkesi, istasyon adı ve kazanılan puan görünür. Beş turun sonunda doğru sayısı, toplam puan ve paylaşılabilir sonuç gösterilir.

Konum bilgisini ülke düzeyinde güvenilir kabul et. Şehir bilgisinin bulunacağına söz verme. Radyo dizinindeki istasyon sayısını arayüze sabit yazma. Uçak modunda kayıtlı istatistikler açılabilsin. Canlı ses için internet gerektiğini ilk başarısız bağlantıda Türkçe anlat.

## 2. Oyun kurallarını önce saf Dart tarafında doğrula

| Mod | Oturum | Kabul ölçütü |
| --- | --- | --- |
| Klasik | 5 tur, 4 şık | Her turda dört farklı ülke ve bir doğru seçenek var. |
| Günlük Av | Yerel takvim günü için aynı 5 ülke | Aynı gün ve sürümde ülke ve seçenek sırası tekrarlanabilir. O anki canlı içerik değişebilir. Bozuk yayın günün ülkesini değiştirmez. |
| Harita | 5 tur, işaretleme ile tahmin | Dokunulan nokta ve gerçek konum yalnızca tahminden sonra birlikte gösterilir. Ülke merkezi kullanılan kayıtlarda yaklaşık konum belirtilir. |
| Sonsuz | 3 can | Yanlış cevap bir can düşürür. Üçüncü hatada oyun biter. Ağ arızası can düşürmez. |

Mevcut puanlama fonksiyonlarını tek kaynak olarak kullan. Dört şıkta doğru tahmin 600 temel puan ve en fazla 400 hız puanı getirir. İpucu 250 puan düşürür. Tek seferlik 10 saniye uzatmada hız bonusu sıfırdır. Yanlış cevap sıfırdır. Harita puanında mevcut mesafe ve yakınlık kurallarını okuyup kullanıcıya doğru anlat. En yakın ülke merkezini bulmak siyasi sınır tespiti değildir. Sınır doğruluğu istenirse lisanslı ülke çokgenleri ve sınır testleri ayrı geliştirme işi olsun.

## 3. Radyo bulma ve oynatma zincirini kur

1. Ülkeyi seç, ardından Radio Browser’dan o ülkenin adaylarını al. Çok radyosu olan birkaç ülkenin oyunu tek başına belirlemesini önle. İsteklerde tanınabilir bir User-Agent kullan. Sunucu hatasında alternatif sunucuya geç. Dinamik sunucu keşfi için resmi API kılavuzundaki DNS yöntemini esas al. Kaynak: https://api.radio-browser.info/
2. Ülke kodu, UUID, çözümlenmiş akış adresi, codec, koordinat ve varsa bölge bilgisini ayrıştır. Eksik meta veri tek başına başka geçerli kayıtları düşürmesin. Yinelenen adresleri ayıkla. Mevcut oynatıcının desteklediği HTTPS yayınlarını seç.
3. Ön kontrol için sınırlı GET isteği aç. Yanıt başlığı ve ilk boş olmayan ses verisi **birlikte en fazla iki saniyelik** bütçeyi paylaşsın. İlk veri gelir gelmez isteği kapat. HTTP 200 ve HTML hata sayfası, ses yayını sayılmaz.
4. Ön kontrolün geçmesi sesin çözülebildiğini garanti etmez. Oynatıcı hatasını ayrıca yönet. Başarısız adayları aynı kurtarma denemesinde tekrar seçme. Başka yayın bulunursa oyuncu aynı turda kalır. Deneme bütçesi biterse sayacı, puanı ve canı değiştirmeden “Tekrar dene” göster. İnternet geri geldiğinde yeniden denemeye izin ver.
5. Bir sonraki tur için sınırlı ön yükleme yap. Günlük sıra ve oyuncunun o an dinlediği yayın, arka plan isteğinin bitiş sırasına bağlı olmasın. Oyundan çıkınca istekleri, dinleyicileri ve zamanlayıcıları kapat.
6. Oynatıcı hazır ve oynuyor durumundayken süreyi işlet. Tamponlama, kullanıcı duraklatması ve arka plana geçme süreyi tüketmesin. 20 saniye dolduğunda sesi durdur, tahmine veya tek uzatmaya izin ver. Yanıt ekranında dinleme davranışını tüm giriş yollarında tutarlı tut.

## 4. Ekranları ve yerel kayıtları bağla

- **Ana ekran:** Günlük Av, Klasik, Harita ve Sonsuz modlarını sun. Günlük Av tamamlandıysa kayıtlı sonucu aç. Tarih gece yarısında değişirse bir sonraki oturum yeni günü kullansın.
- **Tur ekranı:** Arama, dinleme, duraklatma, süre sonu, cevap, sonuç ve bağlantı hatası durumlarını ayrı yönet. Ekrana hızlı çift dokunma ikinci tur geçişi veya ikinci puan kaydı üretmesin.
- **Harita:** Küçük ekranda işaret koyma, düzeltme ve onaylama adımlarını dene. Harita döşemeleri yüklenemezse bunu belirt. Harita sağlayıcısının gerekli atfını görünür tut.
- **Sonuç ve istatistik:** Tamamlanan oyunu bir kez kaydet. Günlük sonucu oturumun başladığı tarihe bağla. Ses ve titreşim ayarları yeniden açılışta geri gelsin. Günlük paylaşım metni doğru cevapları açık etmesin.
- **Görsel dil:** Var olan koyu radyo temasını ve Türkçe metinleri koru. Frekans animasyonu ile yükleniyor durumunu ayırt et. Tahminin sonucunu renk yanında metin veya simgeyle de göster. Mikrofon ya da konum iznine ihtiyaç yoktur.

## 5. Sırayla geliştir ve her aşamayı doğrula

| Aşama | Değişiklik | Tamamlanma kanıtı |
| --- | --- | --- |
| Başlangıç | Bağımlılıkları kur, ana dal testlerini çalıştır | Flutter sürümü, mevcut hata ve test sonuçları kayıtlı |
| Dikey kesit | Tek canlı yayın → tahmin → tur sonucu | Android cihaz veya emülatörde tam tur |
| Hata kurtarma | Boş API yanıtı, ölü yayın, yavaş ilk veri, oynatıcı hatası | Sahte servislerle tekrarlanabilir testler |
| Modlar ve kayıt | 5 tur bitişi, 3 can, günlük tekrar, gece yarısı, hızlı çift dokunma | Skor ve ülke sırası beklendiği gibi |
| Android teslimi | Türkçe uygulama adı, ikon, internet izni, kurulum | APK kuruluyor, soğuk açılış ve canlı ses denendi |

Önce `flutter pub get`, ardından `flutter analyze --no-fatal-infos` ve `flutter test` çalıştır. Ağ testlerinde gerçek radyoya bağımlı otomatik test yazma. Ayrıca gerçek ağla en az iki ülkeden yayın dene. Hangi cihazı, hangi istasyonu ve neyi doğruladığını not et. Uygulamayı arka plana alıp geri dön, sesi kes, interneti kapatıp aç, bozuk yayını değiştir ve aynı günlük sonucu ikinci kez kaydetmeye çalış. Fiziksel telefonda dinlenmeyen sesi test edilmiş diye raporlama.

## 6. APK ve kaynak teslimi

Mevcut GitHub Actions iş akışını ve Android üretim betiklerini incele. Proje Android klasörünü derleme sırasında oluşturuyorsa bu adımı temiz bir kopyada da dene. Sürüm numarasını teslim edilecek sürüm için artır. Aynı uygulamanın üzerine kurulacak güncellemede paket kimliği ve imzalayan sertifika uyuşmalı. Özel imzalama anahtarı veya parolasını repoya ekleme. Teslim mesajında indirilebilir APK, kaynak dalı veya proje ZIP’i, sürüm, kısa kurulum adımları ve test sonuçları yer alsın. AAB’yi yalnızca mağaza dağıtımı da istenmişse ayrıca üret. Yayına alma işini kullanıcı açıkça istediğinde yap.
