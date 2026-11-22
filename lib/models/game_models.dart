enum Continent {
  europe('Avrupa'),
  asia('Asya'),
  africa('Afrika'),
  northAmerica('Kuzey Amerika'),
  southAmerica('Güney Amerika'),
  oceania('Okyanusya');

  final String labelTr;
  const Continent(this.labelTr);
}

enum GameMode {
  daily('Günlük Av', 'Her gün tüm dünyada aynı 5 ülke'),
  classic('Klasik Mod', '5 turluk hızlı 4 şıklı yarışma'),
  map('Harita Modu', 'Dünya haritasında konum tahmin et'),
  endless('Sonsuz Mod', '3 can ile en uzun seriyi kur');

  final String labelTr;
  final String subtitleTr;
  const GameMode(this.labelTr, this.subtitleTr);
}

class CountryMeta {
  final String code;
  final String nameTr;
  final String nameEn;
  final Continent continent;
  final String flag;
  final double lat;
  final double lng;

  const CountryMeta({
    required this.code,
    required this.nameTr,
    required this.nameEn,
    required this.continent,
    required this.flag,
    required this.lat,
    required this.lng,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountryMeta &&
          runtimeType == other.runtimeType &&
          code == other.code;

  @override
  int get hashCode => code.hashCode;
}

class VerifiedStation {
  final String stationUuid;
  final String name;
  final String streamUrl;
  final String countryCode;
  final String state;
  final String language;
  final List<String> tags;
  final String codec;
  final int bitrate;
  final double lat;
  final double lng;

  const VerifiedStation({
    required this.stationUuid,
    required this.name,
    required this.streamUrl,
    required this.countryCode,
    required this.state,
    required this.language,
    required this.tags,
    required this.codec,
    required this.bitrate,
    required this.lat,
    required this.lng,
  });

  factory VerifiedStation.fromRadioBrowserJson(
    Map<String, dynamic> json,
    CountryMeta fallbackCountry,
  ) {
    final rawTags = (json['tags'] as String? ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(5)
        .toList();

    final parsedLat = (json['geo_lat'] as num?)?.toDouble();
    final parsedLng = (json['geo_long'] as num?)?.toDouble();

    final validCoords = parsedLat != null &&
        parsedLng != null &&
        (parsedLat.abs() > 0.01 || parsedLng.abs() > 0.01) &&
        parsedLat >= -90 &&
        parsedLat <= 90 &&
        parsedLng >= -180 &&
        parsedLng <= 180;

    return VerifiedStation(
      stationUuid: (json['stationuuid'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? 'Bilinmeyen İstasyon').trim(),
      streamUrl: (json['url_resolved'] as String? ?? '').trim(),
      countryCode:
          (json['countrycode'] as String? ?? fallbackCountry.code).toUpperCase(),
      state: (json['state'] as String? ?? '').trim(),
      language: (json['language'] as String? ?? '').trim(),
      tags: rawTags,
      codec: (json['codec'] as String? ?? '').toUpperCase(),
      bitrate: (json['bitrate'] as num?)?.toInt() ?? 0,
      lat: validCoords ? parsedLat : fallbackCountry.lat,
      lng: validCoords ? parsedLng : fallbackCountry.lng,
    );
  }
}

class PreparedRound {
  final CountryMeta country;
  final VerifiedStation station;
  final List<CountryMeta> choices;

  const PreparedRound({
    required this.country,
    required this.station,
    required this.choices,
  });
}

class RoundResult {
  final int roundNumber;
  final VerifiedStation station;
  final CountryMeta correctCountry;
  final CountryMeta? guessedCountry;
  final double? guessedLat;
  final double? guessedLng;
  final bool isCorrect;
  final double? distanceKm;
  final double timeRemaining;
  final bool usedHint;
  final int points;

  const RoundResult({
    required this.roundNumber,
    required this.station,
    required this.correctCountry,
    required this.guessedCountry,
    this.guessedLat,
    this.guessedLng,
    required this.isCorrect,
    this.distanceKm,
    required this.timeRemaining,
    required this.usedHint,
    required this.points,
  });
}

class DailyCompletionRecord {
  final String dateKey;
  final int challengeNumber;
  final int totalPoints;
  final List<bool> roundOutcomes;

  const DailyCompletionRecord({
    required this.dateKey,
    required this.challengeNumber,
    required this.totalPoints,
    required this.roundOutcomes,
  });
}

class PlayerStats {
  final int dailyStreak;
  final int bestDailyStreak;
  final int bestClassicScore;
  final int bestMapScore;
  final int bestEndlessStreak;
  final int totalGamesPlayed;
  final int totalRoundsPlayed;
  final int totalCorrectGuesses;
  final double volume;
  final bool hapticsEnabled;
  final DailyCompletionRecord? todayDaily;

  const PlayerStats({
    required this.dailyStreak,
    required this.bestDailyStreak,
    required this.bestClassicScore,
    required this.bestMapScore,
    required this.bestEndlessStreak,
    required this.totalGamesPlayed,
    required this.totalRoundsPlayed,
    required this.totalCorrectGuesses,
    required this.volume,
    required this.hapticsEnabled,
    this.todayDaily,
  });

  int get accuracyPercent {
    if (totalRoundsPlayed <= 0) return 0;
    return ((totalCorrectGuesses / totalRoundsPlayed) * 100).round().clamp(0, 100);
  }
}
