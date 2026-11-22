import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/game_models.dart';

class RadioBrowserService {
  static const List<String> _mirrors = [
    'https://de1.api.radio-browser.info',
    'https://nl1.api.radio-browser.info',
    'https://at1.api.radio-browser.info',
  ];

  static const Set<String> _supportedCodecs = {
    'MP3',
    'AAC',
    'AAC+',
    'OGG',
    'OPUS',
  };

  static const List<String> _blockedExtensions = [
    '.m3u8',
    '.m3u',
    '.pls',
    '.asx',
    '.xspf',
  ];

  final http.Client _client;
  int _mirrorIndex = 0;

  RadioBrowserService({http.Client? client}) : _client = client ?? http.Client();

  /// URL ve kodek ön filtresi (yalnızca HTTPS + doğrudan çalınabilir formatlar).
  static bool isCandidateStationEligible(Map<String, dynamic> raw) {
    final url = (raw['url_resolved'] as String? ?? '').trim();
    if (!url.toLowerCase().startsWith('https://')) return false;

    final lowerUrl = url.toLowerCase().split('?').first;
    for (final ext in _blockedExtensions) {
      if (lowerUrl.endsWith(ext)) return false;
    }

    final codec = (raw['codec'] as String? ?? '').trim().toUpperCase();
    if (codec.isNotEmpty && !_supportedCodecs.contains(codec)) {
      return false;
    }

    final lastCheckOk = raw['lastcheckok'];
    if (lastCheckOk is num && lastCheckOk.toInt() != 1) {
      return false;
    }

    return true;
  }

  /// Belirli bir ülke için en popüler canlı HTTPS istasyon adaylarını çeker.
  Future<List<VerifiedStation>> fetchCandidateStationsForCountry(
    CountryMeta country, {
    int limit = 18,
    Random? random,
  }) async {
    for (int attempt = 0; attempt < _mirrors.length; attempt++) {
      final host = _mirrors[(_mirrorIndex + attempt) % _mirrors.length];
      final uri = Uri.parse(
        '$host/json/stations/bycountrycodeexact/${country.code}'
        '?lastcheckok=1&hidebroken=true&order=clickcount&reverse=true&limit=$limit',
      );

      try {
        final response = await _client.get(
          uri,
          headers: const {
            'User-Agent': 'RadyoAvcisi/1.0 (Flutter Mobile App)',
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 4));

        if (response.statusCode == 200) {
          _mirrorIndex = (_mirrorIndex + attempt) % _mirrors.length;
          final decoded = jsonDecode(response.body);
          if (decoded is! List) continue;

          final seenUrls = <String>{};
          final stations = <VerifiedStation>[];

          for (final item in decoded) {
            if (item is! Map<String, dynamic>) continue;
            if (!isCandidateStationEligible(item)) continue;

            final station = VerifiedStation.fromRadioBrowserJson(item, country);
            if (station.streamUrl.isEmpty || seenUrls.contains(station.streamUrl)) {
              continue;
            }
            seenUrls.add(station.streamUrl);
            stations.add(station);
          }

          stations.shuffle(random ?? Random());
          return stations;
        }
      } catch (_) {
        // Sıradaki Radio Browser sunucusunu dene
      }
    }

    return const [];
  }

  void dispose() {
    _client.close();
  }
}
