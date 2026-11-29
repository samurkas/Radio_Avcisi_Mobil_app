import 'dart:math';

import '../data/countries.dart';
import '../data/fallback_stations.dart';
import '../models/game_models.dart';
import 'distractor_service.dart';
import 'radio_browser_service.dart';
import 'stream_validator_service.dart';

class StationQueueService {
  final RadioBrowserService _radioBrowser;
  final StreamValidatorService _validator;
  final GameMode mode;
  final DateTime sessionDate;

  final Set<String> _usedCountryCodes = {};
  late final List<CountryMeta> _plannedCountries;
  final Random _random = Random();
  Future<PreparedRound?>? _prefetched;
  int _nextRound = 1;
  bool _disposed = false;

  StationQueueService({
    required this.mode,
    DateTime? sessionDate,
    RadioBrowserService? radioBrowser,
    StreamValidatorService? validator,
  })  : sessionDate = sessionDate ?? DateTime.now(),
        _radioBrowser = radioBrowser ?? RadioBrowserService(),
        _validator = validator ?? StreamValidatorService() {
    if (mode == GameMode.daily) {
      _plannedCountries = DistractorService.generateDailyCountries(
        this.sessionDate,
        count: 5,
      );
    } else {
      _plannedCountries = <CountryMeta>[];
    }
  }

  Future<PreparedRound> fetchNextRound() async {
    final roundNumber = _nextRound;
    final pending = _prefetched;
    _prefetched = null;
    final round = (await pending) ?? await _prepare(roundNumber, {});
    _nextRound++;
    if (!_disposed && (mode == GameMode.endless || _nextRound <= 5)) {
      _prefetched = _prefetch(_nextRound);
    }
    return round;
  }

  Future<PreparedRound?> _prefetch(int number) async {
    try {
      return await _prepare(number, {});
    } on StateError {
      return null;
    } on Exception {
      return null;
    }
  }

  Future<PreparedRound> reportBrokenAndGetReplacement(
    PreparedRound brokenRound, {
    Set<String>? excludedUrls,
  }) async {
    final excluded = {...?excludedUrls, brokenRound.station.streamUrl};
    final station = await _findStation(brokenRound.country, excluded);
    if (station != null) {
      return PreparedRound(
          country: brokenRound.country,
          station: station,
          choices: brokenRound.choices);
    }
    if (mode == GameMode.daily) throw StateError('Bu ülke için yayın yok.');
    // Let the next round reserve its country before choosing a substitute.
    await _prefetched;
    return _prepare(_nextRound - 1, excluded);
  }

  Future<PreparedRound> _prepare(int number, Set<String> excluded) async {
    final attempted = <String>{};
    for (var i = 0; i < (mode == GameMode.daily ? 1 : 3); i++) {
      if (_disposed) throw StateError('Oyun kapandı.');
      final country = mode == GameMode.daily
          ? _plannedCountries[number - 1]
          : DistractorService.pickNextCountry(
              excludedCountryCodes: {..._usedCountryCodes, ...attempted},
              random: _random);
      attempted.add(country.code);
      final station = await _findStation(country, excluded);
      if (station != null) return _wrapPreparedRound(country, station);
    }
    if (mode != GameMode.daily) {
      for (final station in kFallbackStations) {
        if (_disposed) break;
        if (!excluded.add(station.streamUrl) ||
            _usedCountryCodes.contains(station.countryCode)) {
          continue;
        }
        final country = findCountryByCode(station.countryCode);
        if (country != null &&
            await _validator.validateStream(station.streamUrl)) {
          return _wrapPreparedRound(country, station);
        }
      }
    }
    throw StateError('Çalışan yayın bulunamadı.');
  }

  Future<VerifiedStation?> _findStation(
      CountryMeta country, Set<String> excluded) async {
    if (_disposed) throw StateError('Oyun kapandı.');
    final candidates = await _radioBrowser
        .fetchCandidateStationsForCountry(country, limit: 15, random: _random);
    final stations = [
      ...candidates.where((s) => !excluded.contains(s.streamUrl)).take(5),
      ...kFallbackStations.where((s) => s.countryCode == country.code),
    ];
    for (final station in stations) {
      if (_disposed) throw StateError('Oyun kapandı.');
      if (excluded.add(station.streamUrl) &&
          await _validator.validateStream(station.streamUrl)) {
        return station;
      }
    }
    return null;
  }

  PreparedRound _wrapPreparedRound(
    CountryMeta country,
    VerifiedStation station,
  ) {
    _usedCountryCodes.add(country.code);
    final SeededRandom? dailyRng = mode == GameMode.daily
        ? SeededRandom.fromDateKey(
            'choices-${DistractorService.formatDateKey(sessionDate)}-${country.code}',
          )
        : null;

    final choices = DistractorService.buildFourChoices(
      correctCountry: country,
      seededRandom: dailyRng,
      random: _random,
    );

    return PreparedRound(
      country: country,
      station: station,
      choices: choices,
    );
  }

  void dispose() {
    _disposed = true;
    _prefetched = null;
    _radioBrowser.dispose();
  }
}
