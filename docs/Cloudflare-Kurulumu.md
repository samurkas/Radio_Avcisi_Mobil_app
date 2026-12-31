# Radyo Avcısı — Cloudflare Workers & D1 Kurulumu

Google oturumu Firebase Authentication üzerinde kalır. Cloudflare Worker, Firebase kimlik belirtecini (JWT) doğrular. Günlük Av, sıralamalar, kullanıcı adları, 10 dakikalık istasyon önbelleği, favoriler, **Dünya Ses Pasaportu**, **Yakalanan Şarkılar (Trackbook)** ve beta geri bildirimleri **Cloudflare D1** üzerinde saklanır.

## Mimari Özeti

- **D1 geçişleri (`worker/migrations/`):**
  - `0001_league.sql` — Günlük turlar (`sessions`), seriler (`profiles`) ve sıralamalar (`scores`)
  - `0002_usernames.sql` — Benzersiz kullanıcı adları (`usernames`) ve moderasyon
  - `0003_app_foundation.sql` — İstasyon önbelleği, bulut favoriler (`favorites`) ve beta geri bildirimleri (`beta_feedback`)
  - `0004_passport_and_tracks.sql` — Bulut pasaport damgaları (`passport_stamps`) ve yakalanan şarkılar (`saved_tracks`)
- **API uçları (`worker/router.mjs`):**
  - `/radioDaily`, `/radioBoard`, `/radioUsername`, `/radioAccount`, `/radioFeedback`, `/radioFavorites`, `/radioPassport`, `/radioTracks`
- **Herkese açık yasal sayfalar:**
  - `/gizlilik` (`worker/privacy.html`)
  - `/kullanim-kosullari` (`worker/terms.html`)
  - `/hesap-sil` (`worker/delete-account.html`)

## Kurulum Adımları

1. [Cloudflare hesabını aç](https://dash.cloudflare.com/sign-up) ve e-postanı doğrula. Workers & Pages ekranında ücretsiz bir `workers.dev` alt alanı seç.
2. Hesabın **Account ID** değerini kopyala. GitHub deposunda **Settings → Secrets and variables → Actions → Variables → New repository variable** yoluyla `CLOUDFLARE_ACCOUNT_ID` adıyla kaydet.
3. [Cloudflare API Tokens](https://dash.cloudflare.com/profile/api-tokens) ekranında hesabınla sınırlandırılmış bir belirteç oluştur. İzinler **Workers Scripts → Edit** ve **D1 → Edit** olmalı. GitHub Actions **Secrets** sekmesinde `CLOUDFLARE_API_TOKEN` adıyla sakla. Tokenı yalnızca GitHub secret alanına gir.
4. **Actions → Radyo Avcısı Cloudflare → Run workflow → main** çalıştır. (İş akışı ayrıca `[deploy-worker]` içeren `main` commit'lerinde de otomatik çalışır.) İşlem `radyo-avcisi` D1 veritabanını kontrol eder, `0001`–`0004` SQL geçişlerini uygular, Worker'ı yayımlar ve yasal sayfaları doğrular.
5. GitHub Actions **Variables** sekmesine `RADIO_WORKER_URL` olarak tam `https://...workers.dev` adresini ekle. Ardından **Actions → Radyo Avcısı Android → Run workflow → main** (veya `v*` etiketi ile **Radyo Avcısı Release**) çalıştırarak APK/AAB derle.
6. Yerel geliştirme ve test komutları:
   ```bash
   npm ci --prefix worker
   npm test --prefix worker
   flutter run --dart-define=RADIO_WORKER_URL=https://radyo-avcisi.ALTALAN.workers.dev
   ```

> **Bilgi:** Telefonda Google ile giriş için APK/AAB imzasının SHA-1 parmak izi Firebase Android kaydına ekli olmalıdır. Ayrıntılar için [Firebase ve Android imza kurulumu](Firebase-Kurulumu.md) belgesine bakabilirsin.

[Workers Free sınırları](https://developers.cloudflare.com/workers/platform/limits/) · [D1 Free sınırları](https://developers.cloudflare.com/d1/platform/pricing/)

### Mevcut `radyo-test.jks` ile sabit imza

Android derlemesinden önce Windows PowerShell'de aşağıdaki komutla anahtarının Base64 gösterimini panoya kopyala. GitHub Actions **Secrets** bölümüne `RADIO_KEYSTORE_BASE64` ve `RADIO_KEYSTORE_PASSWORD` olarak kaydet. Bu gizli değerleri sohbete veya depoya yazma.

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\radyo-test.jks")) | Set-Clipboard
```
