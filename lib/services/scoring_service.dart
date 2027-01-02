import 'dart:math';

import '../core/app_brand.dart';
import '../data/countries.dart';
import '../models/game_models.dart';

class ScoringService {
  static const double defaultRoundSeconds = 20.0;
  static const int baseCorrectPoints = 600;
  static const int maxSpeedBonus = 400;
  static const int hintPenalty = 250;
  static const int minCorrectPoints = 100;

  /// 4 Şıklı Mod Puanlaması:
  /// P = max(100, 600 + 400 * (t_kalan / t_toplam) - H)
  /// Ek süre (+10 sn) alındıysa hız bonusu 0 olarak hesaplanır.
  static int calculateChoiceScore({
    required bool isCorrect,
    required double timeRemaining,
    double totalTime = defaultRoundSeconds,
    bool usedHint = false,
    bool extendedTime = false,
  }) {
    if (!isCorrect) return 0;

    final double speedBonus = extendedTime
        ? 0.0
        : maxSpeedBonus * (timeRemaining / totalTime).clamp(0.0, 1.0);
    final int penalty = usedHint ? hintPenalty : 0;
    final int raw = (baseCorrectPoints + speedBonus - penalty).round();
    return max(minCorrectPoints, raw);
  }

  /// Haversine formülü ile iki koordinat arası kuş uçuşu mesafe (km).
  static double haversineDistanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);

    final a = pow(sin(dLat / 2), 2) +
        cos(_degToRad(lat1)) * cos(_degToRad(lat2)) * pow(sin(dLng / 2), 2);
    final c = 2 * asin(sqrt(a.clamp(0.0, 1.0)));
    return earthRadiusKm * c;
  }

  /// Harita Modu Puanlaması:
  /// Ülke doğruysa 1000 puan, değilse round(1000 * exp(-d / 2000))
  static int calculateMapScore({
    required double distanceKm,
    required bool exactCountryMatch,
    bool usedHint = false,
  }) {
    final baseScore = exactCountryMatch
        ? 1000
        : (1000.0 * exp(-distanceKm / 2000.0)).round();
    if (!usedHint) return baseScore;
    return max(0, baseScore - hintPenalty);
  }

  static CountryMeta findNearestCountry(double lat, double lng) {
    CountryMeta nearest = kCuratedCountries.first;
    double bestDist = double.infinity;

    for (final country in kCuratedCountries) {
      final d = haversineDistanceKm(lat, lng, country.lat, country.lng);
      if (d < bestDist) {
        bestDist = d;
        nearest = country;
      }
    }
    return nearest;
  }

  static String buildShareSummary({
    required GameMode mode,
    required List<RoundResult> results,
    required int totalPoints,
    int? challengeNumber,
    int? dailyStreak,
    bool isEn = false,
  }) {
    final outcomes = results.map((r) {
      if (mode == GameMode.map) {
        if (r.points >= 800) return '🟢';
        if (r.points >= 400) return '🟡';
        return '🔴';
      }
      return r.isCorrect ? '🟢' : '🔴';
    }).join();

    return buildShareSummaryFromEmojis(
      mode: mode,
      emojiBar: outcomes,
      totalPoints: totalPoints,
      challengeNumber: challengeNumber,
      dailyStreak: dailyStreak,
      correctCount: results.where((r) => r.isCorrect).length,
      isEn: isEn,
    );
  }

  static String buildShareSummaryFromEmojis({
    required GameMode mode,
    required String emojiBar,
    required int totalPoints,
    int? challengeNumber,
    int? dailyStreak,
    int? correctCount,
    bool isEn = false,
  }) {
    final buffer = StringBuffer();
    final modeTitle = isEn
        ? switch (mode) {
            GameMode.daily => 'Daily Hunt',
            GameMode.classic => 'Classic Mode',
            GameMode.map => 'Map Mode',
            GameMode.endless => 'Endless Mode',
          }
        : mode.labelTr;

    if (mode == GameMode.daily && challengeNumber != null) {
      buffer.writeln(
        isEn
            ? '📻 ${AppBrand.appName} — Daily Hunt #$challengeNumber'
            : '📻 ${AppBrand.appName} — Günlük Av #$challengeNumber',
      );
    } else {
      buffer.writeln('📻 ${AppBrand.appName} — $modeTitle');
    }

    final ptsLabel = isEn ? 'pts' : 'Puan';
    buffer.writeln(
      '$emojiBar | ${_formatThousands(totalPoints, sep: isEn ? ',' : '.')} $ptsLabel',
    );

    if (mode == GameMode.daily && dailyStreak != null && dailyStreak > 0) {
      buffer.writeln(
        isEn ? '🔥 Streak: $dailyStreak Days' : '🔥 Seri: $dailyStreak Gün',
      );
    } else if (mode == GameMode.endless && correctCount != null) {
      buffer.writeln(
        isEn
            ? '🎧 Correct Guesses: $correctCount'
            : '🎧 Doğru Tahmin: $correctCount',
      );
    }

    return buffer.toString().trim();
  }

  static String _formatThousands(int value, {String sep = '.'}) {
    final str = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final remaining = str.length - i;
      buf.write(str[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buf.write(sep);
      }
    }
    return buf.toString();
  }

  static double _degToRad(double deg) => deg * (pi / 180.0);
}
