import 'dart:io';

Future<List<String>> lookupRadioBrowserMirrors() async {
  try {
    final addresses = await InternetAddress.lookup(
      'all.api.radio-browser.info',
    ).timeout(const Duration(seconds: 2));
    final discoveredHosts = <String>{};
    for (final addr in addresses.take(5)) {
      try {
        final resolved = await addr.reverse().timeout(
          const Duration(seconds: 1),
        );
        final host = resolved.host.trim();
        if (host.endsWith('.api.radio-browser.info')) {
          discoveredHosts.add('https://$host');
        }
      } catch (_) {
        continue;
      }
    }
    return discoveredHosts.toList();
  } catch (_) {
    // DNS keşfi başarısız olursa yerleşik yedek aynalarla devam et.
    return const [];
  }
}
