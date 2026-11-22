import 'dart:async';
import 'dart:collection';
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

  final Queue<PreparedRound> _buffer = Queue<PreparedRound>();
  final Set<String> _usedCountryCodes = <String>{};
  final Set<String> _failedStreamUrls = <String>{};

  late final List<CountryMeta> _plannedCountries;
  int _plannedCursor = 0;
  int _fallbackCursor = 0;
  int _consecutiveFailures = 0;
  bool _isRefilling = false;
  bool _disposed = false;
  final Random _random = Random();

  static const int _targetBufferSize = 2;
  static const int _maxConsecutiveFailures = 6;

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

  int get bufferedCount => _buffer.length;

  /// İlk turu hazırlar ve hemen arka planda sonraki turu tampona doldurmaya başlar.
  Future<PreparedRound> fetchNextRound() async {
    if (_buffer.isNotEmpty) {
      final next = _buffer.removeFirst();
      _triggerBackgroundRefill();
      return next;
    }

    final prepared = await _buildSinglePreparedRound();
    _triggerBackgroundRefill();
    return prepared;
  }

  /// Oynatma sırasında bozulan veya sessiz kalan yayını kara listeye alır ve
  /// yeni bir doğrulanmış istasyon döndürür.
  Future<PreparedRound> reportBrokenAndGetReplacement(
    PreparedRound brokenRound,
  ) async {
    _failedStreamUrls.add(brokenRound.station.streamUrl);

    // Önce aynı ülke için başka bir canlı istasyon bulmayı dene
    final sameCountryReplacement = await _findVerifiedStationForCountry(
      brokenRound.country,
    );
    if (sameCountryReplacement != null) {
      return PreparedRound(
        country: brokenRound.country,
        station: sameCountryReplacement,
        choices: brokenRound.choices,
      );
    }

    // Aynı ülkede bulunamazsa kuyruktaki sonraki hazır tura geç
    return fetchNextRound();
  }

  void _triggerBackgroundRefill() {
    if (_disposed || _isRefilling) return;
    if (mode == GameMode.daily && _plannedCursor >= _plannedCountries.length) {
      return;
    }
    if (_buffer.length >= _targetBufferSize) return;

    _isRefilling = true;
    unawaited(_refillLoop());
  }

  Future<void> _refillLoop() async {
    try {
      while (!_disposed && _buffer.length < _targetBufferSize) {
        if (mode == GameMode.daily &&
            _plannedCursor >= _plannedCountries.length) {
          break;
        }
        final round = await _buildSinglePreparedRound();
        if (_disposed) break;
        _buffer.addLast(round);
      }
    } finally {
      _isRefilling = false;
    }
  }

  Future<PreparedRound> _buildSinglePreparedRound() async {
    while (_consecutiveFailures < _maxConsecutiveFailures) {
      final targetCountry = _pickTargetCountry();
      final station = await _findVerifiedStationForCountry(targetCountry);

      if (station != null) {
        _consecutiveFailures = 0;
        _usedCountryCodes.add(targetCountry.code);
        return _wrapPreparedRound(targetCountry, station);
      }

      _consecutiveFailures++;
    }

    // Ardışık 6 başarısızlıktan sonra güvenli yedek havuza düş
    _consecutiveFailures = 0;
    return _pickFallbackRound();
  }

  CountryMeta _pickTargetCountry() {
    if (mode == GameMode.daily && _plannedCursor < _plannedCountries.length) {
      final country = _plannedCountries[_plannedCursor];
      _plannedCursor++;
      return country;
    }

    final country = DistractorService.pickNextCountry(
      excludedCountryCodes: _usedCountryCodes,
      random: _random,
    );
    _usedCountryCodes.add(country.code);
    return country;
  }

  Future<VerifiedStation?> _findVerifiedStationForCountry(
    CountryMeta country,
  ) async {
    final candidates = await _radioBrowser.fetchCandidateStationsForCountry(
      country,
      limit: 15,
      random: _random,
    );

    if (candidates.isEmpty) return null;

    // En fazla 5 adayı 2 saniyelik doğrulamadan geçir
    final maxChecks = min(5, candidates.length);
    for (int i = 0; i < maxChecks; i++) {
      final candidate = candidates[i];
      if (_failedStreamUrls.contains(candidate.streamUrl)) continue;

      final ok = await _validator.validateStream(candidate.streamUrl);
      if (ok) {
        return candidate;
      } else {
        _failedStreamUrls.add(candidate.streamUrl);
      }
    }

    return null;
  }

  Future<PreparedRound> _pickFallbackRound() async {
    for (int i = 0; i < kFallbackStations.length; i++) {
      final station =
          kFallbackStations[(_fallbackCursor + i) % kFallbackStations.length];
      if (_failedStreamUrls.contains(station.streamUrl)) continue;

      final ok = await _validator.validateStream(station.streamUrl);
      if (ok) {
        _fallbackCursor = (_fallbackCursor + i + 1) % kFallbackStations.length;
        final country =
            findCountryByCode(station.countryCode) ?? kCuratedCountries.first;
        return _wrapPreparedRound(country, station);
      }
    }

    // Son çare: doğrudan sıradaki fallback istasyonu döndür
    final station =
        kFallbackStations[_fallbackCursor % kFallbackStations.length];
    _fallbackCursor++;
    final country =
        findCountryByCode(station.countryCode) ?? kCuratedCountries.first;
    return _wrapPreparedRound(country, station);
  }

  PreparedRound _wrapPreparedRound(
    CountryMeta country,
    VerifiedStation station,
  ) {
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
    _buffer.clear();
    _radioBrowser.dispose();
  }
}
