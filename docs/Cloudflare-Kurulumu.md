# Radyo Avcısı için ücretsiz yarışma sunucusu

Google oturumu Radio Master Firebase projesinde kalır. Worker, Firebase kimlik belirtecini doğrular. Günlük yarışma, kişisel seri ve üç puan tablosu Cloudflare D1'da saklanır. Bu kurulum yeni bir lig açar.

1. [Cloudflare hesabını aç](https://dash.cloudflare.com/sign-up) ve e-postanı doğrula. Workers & Pages ekranında istendiğinde ücretsiz bir workers.dev alt alanı seç.
2. Hesabın **Account ID** değerini kopyala. GitHub deposunda **Settings → Secrets and variables → Actions → Variables → New repository variable** yoluyla `CLOUDFLARE_ACCOUNT_ID` adıyla kaydet.
3. [Cloudflare API Tokens](https://dash.cloudflare.com/profile/api-tokens) ekranında kendi hesabınla sınırlandırılmış bir belirteç oluştur. Hesap izinleri **Workers Scripts → Edit** ve **D1 → Edit** olmalı. GitHub'da aynı Actions ayarının **Secrets** sekmesinde `CLOUDFLARE_API_TOKEN` adıyla sakla. Tokenı yalnızca GitHub secret alanına gir.
4. **Actions → Radyo Avcısı Cloudflare → Run workflow → main**. İşlem `radyo-avcisi` veritabanını oluşturur, SQL geçişlerini uygular ve Worker'ı yayımlar. Son adımda gösterilen tam HTTPS workers.dev adresini kopyala.
5. GitHub Actions **Variables** sekmesine `RADIO_WORKER_URL` ekle. Değer olarak önceki adımın tam adresini yaz. Var olan `RADIO_GOOGLE_SERVICES_JSON` secret'ı Android istemci yapılandırmasını sağlar. Sonra **Actions → Radyo Avcısı Android → Run workflow → main** ile APK üret. Yerelde karşılığı `flutter build apk --release --dart-define=RADIO_WORKER_URL=https://radyo-avcisi.ALTALAN.workers.dev` komutudur.
6. Telefonda Google ile giriş yapmak için bu APK'nın SHA-1 değerini Firebase Android kaydına ekle. **Verify the installable APK** adımındaki imza bilgisi o pakete aittir. Android güncellemesinde aynı imzayı kullan. Telefonda günlük seriyi tamamlayıp üç tabloyu aç. Aynı Google hesabıyla yeniden girdiğinde aynı günün skoru görünür.

[Workers Free sınırları](https://developers.cloudflare.com/workers/platform/limits/) · [D1 Free sınırları](https://developers.cloudflare.com/d1/platform/pricing/).

### Mevcut radyo-test.jks ile sabit imza

Android derlemesinden önce Windows PowerShell'de aşağıdaki komutla kendi anahtarının Base64 gösterimini panoya kopyala. GitHub Actions **Secrets** bölümüne `RADIO_KEYSTORE_BASE64` adıyla yapıştır. `RADIO_KEYSTORE_PASSWORD` adlı ikinci secret'a anahtarı oluştururken belirlediğin parolayı gir. Sabit imza için iki değer birlikte kullanılır. Bu gizli değerleri sohbete veya depoya yazma.

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\radyo-test.jks")) | Set-Clipboard
```
