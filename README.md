# Radyo Avcısı v1.2 (Profesyonel Sürüm)

Canlı dünya radyolarını dinleyerek ülkeyi tahmin ettiğin ses odaklı coğrafya oyunu (**Sesli GeoGuessr**).

## v1.2 Düzeltme ve İyileştirmeleri
- **Derleme & Kod Denetimi:** `home_screen.dart` çok satırlı metin sözdizimi hatası giderildi; tüm 24 Dart dosyası dengeli parantez, tırnak ve import kontrolünden geçirildi.
- **Koyu Açılış Ekranı (Cold Start):** Android açılışında beyaz ekran parlamasını önleyen `#0B1120` koyu launch teması eklendi.
- **Özel Uygulama İkonu ve Marka Kimliği:** 1024×1024 uyarlanabilir (adaptive) Android ikonu ve uygulama içi logo (`assets/icon/app_icon.png`).
- **Oyun İçi UX İyileştirmeleri:** 5 turluk üst ilerleme çubuğu, tahmin sonrası sonuç kartına yumuşak otomatik kaydırma, oyundan çıkarken ses seviyesini otomatik kaydetme, arka plan duraklatma ve geri tuşu onay penceresi.
- **Harita Modu Yükseltmesi:** CartoDB Dark Matter Retina (`@2x`) koyu harita katmanı ve tahmin sonrası otomatik yakınlaştırma.
- **Ayarlar, İstatistikler ve Rehber:** Nasıl Oynanır, İstatistikler, Ayarlar (ses, titreşim, istatistik sıfırlama) ve tamamlanan Günlük Av paylaşım kartı.
