import 'dart:math';

import '../data/countries.dart';
import '../models/game_models.dart';

/// Platformdan bağımsız deterministik 32-bit PRNG (Mulberry32).
class SeededRandom {
  int _state;

  SeededRandom(int seed) : _state = seed & 0xFFFFFFFF;

  factory SeededRandom.fromDateKey(String dateKey) {
    int hash = 0x811C9DC5;
    for (final unit in dateKey.codeUnits) {
      hash ^= unit;
      hash = _imul32(hash, 0x01000193);
    }
    return SeededRandom(hash);
  }

  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = _state;
    t = _imul32(t ^ (t >>> 15), t | 1);
    t = (t ^ ((t + _imul32(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  double nextDouble() => nextUint32() / 4294967296.0;

  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError('max 0\'dan büyük olmalıdır.');
    }
    return (nextDouble() * max).floor();
  }

  static int _imul32(int a, int b) {
    final aLow = a & 0xFFFF;
    final aHigh = (a >>> 16) & 0xFFFF;
    final bLow = b & 0xFFFF;
    final bHigh = (b >>> 16) & 0xFFFF;
    final low = aLow * bLow;
    final mid = ((aLow * bHigh + aHigh * bLow) & 0xFFFF) << 16;
    return (low + mid) & 0xFFFFFFFF;
  }
}

class DistractorService {
  static final DateTime _dailyEpoch = DateTime.utc(2026, 11, 1);

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static int dailyChallengeNumber(DateTime date) {
    final normalized = DateTime.utc(date.year, date.month, date.day);
    final diff = normalized.difference(_dailyEpoch).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  static List<CountryMeta> generateDailyCountries(
    DateTime date, {
    int count = 5,
  }) {
    final rng = SeededRandom.fromDateKey('radyo-avcisi-${formatDateKey(date)}');
    final pool = List<CountryMeta>.from(kCuratedCountries);
    _shuffleWithSeeded(pool, rng);

    final selected = <CountryMeta>[];
    final usedContinents = <Continent>{};

    for (final country in pool) {
      if (selected.length >= count) break;
      if (!usedContinents.contains(country.continent)) {
        selected.add(country);
        usedContinents.add(country.continent);
      }
    }

    for (final country in pool) {
      if (selected.length >= count) break;
      if (!selected.contains(country)) {
        selected.add(country);
      }
    }

    return selected;
  }

  static CountryMeta pickNextCountry({
    required Set<String> excludedCountryCodes,
    Random? random,
  }) {
    final rng = random ?? Random();
    final candidates = kCuratedCountries
        .where((c) => !excludedCountryCodes.contains(c.code))
        .toList();

    final source = candidates.isNotEmpty ? candidates : kCuratedCountries;
    return source[rng.nextInt(source.length)];
  }

  static List<CountryMeta> buildFourChoices({
    required CountryMeta correctCountry,
    SeededRandom? seededRandom,
    Random? random,
  }) {
    final sameContinent = kCuratedCountries
        .where(
          (c) =>
              c.code != correctCountry.code &&
              c.continent == correctCountry.continent,
        )
        .toList();

    final otherContinents = kCuratedCountries
        .where((c) => c.continent != correctCountry.continent)
        .toList();

    if (seededRandom != null) {
      _shuffleWithSeeded(sameContinent, seededRandom);
      _shuffleWithSeeded(otherContinents, seededRandom);
    } else {
      final rng = random ?? Random();
      sameContinent.shuffle(rng);
      otherContinents.shuffle(rng);
    }

    final int desiredSameCount = seededRandom != null
        ? (seededRandom.nextInt(2) + 1)
        : ((random ?? Random()).nextInt(2) + 1);

    final actualSameCount = min(desiredSameCount, sameContinent.length);
    final distractors = <CountryMeta>[
      ...sameContinent.take(actualSameCount),
      ...otherContinents.take(3 - actualSameCount),
    ];

    final choices = <CountryMeta>[correctCountry, ...distractors];
    if (seededRandom != null) {
      _shuffleWithSeeded(choices, seededRandom);
    } else {
      choices.shuffle(random ?? Random());
    }

    return choices;
  }

  static void _shuffleWithSeeded<T>(List<T> items, SeededRandom rng) {
    for (int i = items.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final temp = items[i];
      items[i] = items[j];
      items[j] = temp;
    }
  }
}
