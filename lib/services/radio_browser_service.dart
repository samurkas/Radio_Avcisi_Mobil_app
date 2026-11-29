import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/game_models.dart';
import '../models/language_station.dart';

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

  RadioBrowserService({http.Client? client})
    : _client = client ?? http.Client();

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

  Future<List<Map<String, dynamic>>> _rows(String path, int limit) async {
    final first = _mirrorIndex;
    for (var attempt = 0; attempt < _mirrors.length; attempt++) {
      final index = (first + attempt) % _mirrors.length;
      final uri = Uri.parse('${_mirrors[index]}/json/stations/$path').replace(
        queryParameters: {
          'hidebroken': 'true',
          'order': 'clickcount',
          'reverse': 'true',
          'limit': '$limit',
        },
      );
      try {
        final response = await _client
            .get(
              uri,
              headers: const {
                'User-Agent': 'RadyoAvcisi/2.0',
                'Accept': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 4));
        if (response.statusCode != 200) continue;
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is! List) continue;
        _mirrorIndex = index;
        return data.whereType<Map<String, dynamic>>().toList();
      } on Exception {
        continue;
      }
    }
    throw StateError('Radyo dizinine ulaşılamadı.');
  }

  Future<List<LanguageStation>> languageStations(StudyLanguage language) async {
    final rows = await _rows('bylanguageexact/${language.directoryName}', 90);
    final seen = <String>{};
    final stations = <LanguageStation>[];
    for (final row in rows) {
      if (!language.matches(row) ||
          !isCandidateStationEligible(row) ||
          row['name'] is! String ||
          (row['name'] as String).trim().isEmpty) {
        continue;
      }
      final station = LanguageStation.fromJson(row);
      if (seen.add(station.url)) stations.add(station);
    }
    // Keep directory popularity order within each group.
    return [
      ...stations.where((s) => s.spoken),
      ...stations.where((s) => !s.spoken),
    ];
  }

  Future<List<VerifiedStation>> fetchCandidateStationsForCountry(
    CountryMeta country, {
    int limit = 18,
    Random? random,
  }) async {
    try {
      final rows = await _rows('bycountrycodeexact/${country.code}', limit);
      final seen = <String>{};
      final stations = <VerifiedStation>[];
      for (final row in rows) {
        if (!isCandidateStationEligible(row)) continue;
        final station = VerifiedStation.fromRadioBrowserJson(row, country);
        if (seen.add(station.streamUrl)) stations.add(station);
      }
      return stations..shuffle(random ?? Random());
    } on StateError {
      return [];
    }
  }

  void dispose() {
    _client.close();
  }
}
