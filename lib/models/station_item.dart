import '../data/countries.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import 'game_models.dart';
import 'language_station.dart';

class StationItem {
  final String stationUuid;
  final String name;
  final String streamUrl;
  final String countryCode;
  final String countryName;
  final String state;
  final String language;
  final List<String> tags;
  final bool isSpoken;
  final int timestampMs;

  const StationItem({
    required this.stationUuid,
    required this.name,
    required this.streamUrl,
    this.countryCode = '',
    this.countryName = '',
    this.state = '',
    this.language = '',
    this.tags = const [],
    this.isSpoken = false,
    this.timestampMs = 0,
  });

  static String deriveUuid(String url) {
    // Deterministic compact key for stations without a directory UUID.
    final normalized = url.trim().toLowerCase();
    int hash = 0x811c9dc5;
    for (final unit in normalized.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return 'st-${hash.toRadixString(16).padLeft(8, '0')}';
  }

  factory StationItem.fromVerified(
    VerifiedStation station, {
    String? countryName,
  }) {
    final code = station.countryCode.trim().toUpperCase();
    final resolvedCountry =
        countryName ?? findCountryByCode(code)?.nameTr ?? code;
    final spoken = station.tags.any(
      (t) => const {
        'talk',
        'news',
        'speech',
        'culture',
        'information',
        'public radio',
        'current affairs',
      }.contains(t.toLowerCase()),
    );
    return StationItem(
      stationUuid: station.stationUuid.isNotEmpty
          ? station.stationUuid
          : deriveUuid(station.streamUrl),
      name: station.name,
      streamUrl: station.streamUrl,
      countryCode: code,
      countryName: resolvedCountry,
      state: station.state,
      language: station.language,
      tags: station.tags,
      isSpoken: spoken,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory StationItem.fromLanguage(
    LanguageStation station, {
    String? countryName,
    String fallbackLabel = '',
  }) {
    final code = station.country.trim().toUpperCase();
    final resolvedCountry = countryName ??
        (code.isNotEmpty ? (findCountryByCode(code)?.nameTr ?? code) : '');
    return StationItem(
      stationUuid: deriveUuid(station.url),
      name: station.name,
      streamUrl: station.url,
      countryCode: code,
      countryName: resolvedCountry,
      language: fallbackLabel,
      tags: station.tags,
      isSpoken: station.spoken,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory StationItem.fromRevealed(
    RevealedStation station, {
    required String countryCode,
    String? countryName,
  }) {
    final code = countryCode.trim().toUpperCase();
    final resolvedCountry =
        countryName ?? findCountryByCode(code)?.nameTr ?? code;
    return StationItem(
      stationUuid: deriveUuid(station.url),
      name: station.name.isNotEmpty ? station.name : resolvedCountry,
      streamUrl: station.url,
      countryCode: code,
      countryName: resolvedCountry,
      state: station.state,
      language: station.language,
      tags: station.tags,
      isSpoken: station.tags.any(
        (t) => const {'talk', 'news', 'speech', 'culture'}.contains(
          t.toLowerCase(),
        ),
      ),
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory StationItem.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : rawTags is String
        ? rawTags.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final code = (json['countryCode'] as String? ?? '').trim().toUpperCase();
    final url = (json['streamUrl'] as String? ?? '').trim();
    return StationItem(
      stationUuid: (json['stationUuid'] as String? ?? '').trim().isNotEmpty
          ? (json['stationUuid'] as String).trim()
          : deriveUuid(url),
      name: (json['name'] as String? ?? 'İstasyon').trim(),
      streamUrl: url,
      countryCode: code,
      countryName: (json['countryName'] as String? ?? '').trim().isNotEmpty
          ? (json['countryName'] as String).trim()
          : (code.isNotEmpty ? (findCountryByCode(code)?.nameTr ?? code) : ''),
      state: (json['state'] as String? ?? '').trim(),
      language: (json['language'] as String? ?? '').trim(),
      tags: tags,
      isSpoken: json['isSpoken'] == true,
      timestampMs: (json['timestampMs'] as num?)?.toInt() ??
          (json['createdAt'] as num?)?.toInt() ??
          0,
    );
  }

  Map<String, dynamic> toJson() => {
    'stationUuid': stationUuid,
    'name': name,
    'streamUrl': streamUrl,
    'countryCode': countryCode,
    'countryName': countryName,
    'state': state,
    'language': language,
    'tags': tags,
    'isSpoken': isSpoken,
    'timestampMs': timestampMs,
  };

  Map<String, dynamic> toCloudPayload() => {
    'stationUuid': stationUuid,
    'name': name.length > 160 ? name.substring(0, 160) : name,
    'streamUrl': streamUrl,
    'countryCode': countryCode,
    'language': language.length > 64 ? language.substring(0, 64) : language,
    'tags': tags.join(',').length > 200
        ? tags.join(',').substring(0, 200)
        : tags.join(','),
  };

  NowPlayingStation toNowPlaying() {
    final subtitleParts = <String>[
      if (state.isNotEmpty) state,
      if (isSpoken) 'Konuşma / haber' else if (tags.isNotEmpty) tags.first,
    ];
    return NowPlayingStation(
      name: name,
      streamUrl: streamUrl,
      countryLabel: countryName,
      subtitle: subtitleParts.join(' · '),
      isSpoken: isSpoken,
      stationUuid: stationUuid,
      countryCode: countryCode,
      language: language,
      tags: tags,
    );
  }

  factory StationItem.fromNowPlaying(NowPlayingStation s) => StationItem(
    stationUuid: s.stationUuid.isNotEmpty
        ? s.stationUuid
        : deriveUuid(s.streamUrl),
    name: s.name,
    streamUrl: s.streamUrl,
    countryCode: s.countryCode,
    countryName: s.countryLabel,
    language: s.language,
    tags: s.tags,
    isSpoken: s.isSpoken,
    timestampMs: DateTime.now().millisecondsSinceEpoch,
  );
}

class PassportStamp {
  final String countryCode;
  final int firstDiscoveredMs;
  final String source; // 'listen' | 'challenge'
  final String stationName;
  final int discoverCount;

  const PassportStamp({
    required this.countryCode,
    required this.firstDiscoveredMs,
    required this.source,
    this.stationName = '',
    this.discoverCount = 1,
  });

  factory PassportStamp.fromJson(Map<String, dynamic> json) => PassportStamp(
    countryCode: (json['countryCode'] as String? ?? '').toUpperCase(),
    firstDiscoveredMs: (json['firstDiscoveredMs'] as num?)?.toInt() ?? 0,
    source: (json['source'] as String? ?? 'listen'),
    stationName: (json['stationName'] as String? ?? '').trim(),
    discoverCount: (json['discoverCount'] as num?)?.toInt() ?? 1,
  );

  Map<String, dynamic> toJson() => {
    'countryCode': countryCode,
    'firstDiscoveredMs': firstDiscoveredMs,
    'source': source,
    'stationName': stationName,
    'discoverCount': discoverCount,
  };

  Map<String, dynamic> toCloudPayload() => {
    'countryCode': countryCode.trim().toUpperCase(),
    'firstDiscoveredMs': firstDiscoveredMs,
    'source': source == 'challenge' ? 'challenge' : 'listen',
    'stationName':
        stationName.length > 160 ? stationName.substring(0, 160) : stationName,
    'discoverCount': discoverCount < 1 ? 1 : discoverCount,
  };
}

class SavedTrack {
  final String trackId;
  final String title;
  final String stationName;
  final String streamUrl;
  final String countryCode;
  final String countryName;
  final int capturedAt;

  const SavedTrack({
    required this.trackId,
    required this.title,
    this.stationName = '',
    this.streamUrl = '',
    this.countryCode = '',
    this.countryName = '',
    required this.capturedAt,
  });

  static String deriveTrackId(String title, [String stationName = '']) {
    final normalized =
        '${title.trim().toLowerCase()}|${stationName.trim().toLowerCase()}';
    int hash = 0x811c9dc5;
    for (final unit in normalized.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return 'tk-${hash.toRadixString(16).padLeft(8, '0')}';
  }

  factory SavedTrack.fromNowPlaying({
    required String title,
    required NowPlayingStation station,
    int? capturedAt,
  }) {
    final cleanTitle = title.trim();
    return SavedTrack(
      trackId: deriveTrackId(cleanTitle, station.name),
      title: cleanTitle,
      stationName: station.name.trim(),
      streamUrl: station.streamUrl.trim(),
      countryCode: station.countryCode.trim().toUpperCase(),
      countryName: station.countryLabel.trim(),
      capturedAt: capturedAt ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory SavedTrack.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] as String? ?? '').trim();
    final stationName = (json['stationName'] as String? ?? '').trim();
    final rawId = (json['trackId'] as String? ?? '').trim();
    return SavedTrack(
      trackId: rawId.isNotEmpty ? rawId : deriveTrackId(title, stationName),
      title: title,
      stationName: stationName,
      streamUrl: (json['streamUrl'] as String? ?? '').trim(),
      countryCode: (json['countryCode'] as String? ?? '').trim().toUpperCase(),
      countryName: (json['countryName'] as String? ?? '').trim(),
      capturedAt: (json['capturedAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'trackId': trackId,
    'title': title,
    'stationName': stationName,
    'streamUrl': streamUrl,
    'countryCode': countryCode,
    'countryName': countryName,
    'capturedAt': capturedAt,
  };

  Map<String, dynamic> toCloudPayload() {
    final cleanStream = streamUrl.trim();
    final safeStream = cleanStream.toLowerCase().startsWith('https://')
        ? (cleanStream.length > 512 ? cleanStream.substring(0, 512) : cleanStream)
        : '';
    return {
      'trackId': trackId.length > 128 ? trackId.substring(0, 128) : trackId,
      'title': title.length > 200 ? title.substring(0, 200) : title,
      'stationName':
          stationName.length > 160 ? stationName.substring(0, 160) : stationName,
      'streamUrl': safeStream,
      'countryCode':
          countryCode.length > 8 ? countryCode.substring(0, 8) : countryCode,
      'countryName':
          countryName.length > 80 ? countryName.substring(0, 80) : countryName,
      'capturedAt': capturedAt,
    };
  }

  Uri get youtubeMusicSearchUri =>
      Uri.https('music.youtube.com', '/search', {'q': title.trim()});

  Uri get spotifySearchUri => Uri(
    scheme: 'https',
    host: 'open.spotify.com',
    pathSegments: ['search', title.trim()],
  );
}
