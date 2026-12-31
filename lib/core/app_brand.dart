/// Uygulama genelinde marka, ağ kimliği ve yasal URL sabitleri.
///
/// Global isim seçildiğinde [appName] ve [userAgent] tek noktadan güncellenir.
class AppBrand {
  AppBrand._();

  static const String appName = 'Radyo Avcısı';
  static const String tagline = 'Dünyanın canlı sesine bağlan.';
  static const String packageId = 'com.radyoavcisi.radyo_avcisi';
  static const String userAgent = 'RadyoAvcisi/2.2';
  static const String workerUrl = String.fromEnvironment('RADIO_WORKER_URL');

  static Uri? get privacyUri => _legalUri('/gizlilik');
  static Uri? get termsUri => _legalUri('/kullanim-kosullari');
  static Uri? get deleteAccountUri => _legalUri('/hesap-sil');

  static Uri? _legalUri(String path) {
    final trimmed = workerUrl.trim();
    if (trimmed.isEmpty) return null;
    final base = Uri.tryParse(trimmed);
    if (base == null || !base.hasScheme) return null;
    return base.resolve(path);
  }
}
