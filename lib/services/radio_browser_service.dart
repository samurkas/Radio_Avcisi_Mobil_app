import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../core/app_brand.dart';
import '../models/game_models.dart';
import '../models/language_station.dart';

class RadioBrowserService {
  static const List<String> _fallbackMirrors = [
    'https://de1.api.radio-browser.info',
    'https://de2.api.radio-browser.info',
    'https://nl1.api.radio-browser.info',
    'https://at1.api.radio-browser.info',
    'https://fi1.api.radio-browser.info',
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
  final bool _allowDnsDiscovery;
  List<String> _mirrors = List<String>.from(_fallbackMirrors);
  bool _discovered = false;
  int _mirrorIndex = 0;

  RadioBrowserService({http.Client? client})
    : _client = client ?? http.Client(),
      _allowDnsDiscovery = client == null;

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

  Future<void> _ensureMirrorsDiscovered() async {
    if (_discovered || !_allowDnsDiscovery) return;
    _discovered = true;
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
      if (discoveredHosts.isNotEmpty) {
        final merged = <String>[
          ...discoveredHosts,
          ..._fallbackMirrors.where((m) => !discoveredHosts.contains(m)),
        ];
        _mirrors = merged;
      }
    } catch (_) {
      // DNS keşfi başarısız olursa yerleşik yedek aynalarla devam et.
    }
  }

  Future<List<Map<String, dynamic>>> _rows(
    String path,
    Map<String, String> query,
  ) async {
    await _ensureMirrorsDiscovered();
    final first = _mirrorIndex;
    for (var attempt = 0; attempt < _mirrors.length; attempt++) {
      final index = (first + attempt) % _mirrors.length;
      final uri = Uri.parse('${_mirrors[index]}/json/stations/$path').replace(
        queryParameters: query,
      );
      try {
        final response = await _client
            .get(
              uri,
              headers: const {
                'User-Agent': AppBrand.userAgent,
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
    final rows = await _rows('bylanguageexact/${language.directoryName}', {
      'hidebroken': 'true',
      'order': 'clickcount',
      'reverse': 'true',
      'limit': '90',
    });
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
      final rows = await _rows('bycountrycodeexact/${country.code}', {
        'hidebroken': 'true',
        'order': 'clickcount',
        'reverse': 'true',
        'limit': '$limit',
      });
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
