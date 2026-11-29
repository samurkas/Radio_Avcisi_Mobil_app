import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:radyo_avcisi/models/game_models.dart';
import 'package:radyo_avcisi/services/distractor_service.dart';
import 'package:radyo_avcisi/services/radio_browser_service.dart';
import 'package:radyo_avcisi/services/station_queue_service.dart';
import 'package:radyo_avcisi/services/storage_service.dart';
import 'package:radyo_avcisi/services/stream_validator_service.dart';
import 'dart:math';

class _Directory extends RadioBrowserService {
  @override
  Future<List<VerifiedStation>> fetchCandidateStationsForCountry(
      CountryMeta country,
      {int limit = 18,
      Random? random}) async {
    return [
      for (final feed in ['one', 'two'])
        VerifiedStation.fromRadioBrowserJson({
          'url_resolved': 'https://example.test/${country.code}/$feed',
        }, country)
    ];
  }
}

class _Probe extends StreamValidatorService {
  bool available = true;
  @override
  Future<bool> validateStream(String url) async => available;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 11, 23);
  test('Günlük yayın bulunamadığında tur ve sonraki ülkeler korunur', () async {
    final probe = _Probe()..available = false;
    final q = StationQueueService(
        mode: GameMode.daily,
        sessionDate: date,
        radioBrowser: _Directory(),
        validator: probe);
    addTearDown(q.dispose);
    await expectLater(q.fetchNextRound(), throwsStateError);
    probe.available = true;
    final first = await q.fetchNextRound();
    final replacement = await q.reportBrokenAndGetReplacement(first);
    expect(replacement.country, first.country);
    expect(replacement.choices, first.choices);
    expect(replacement.station.streamUrl, isNot(first.station.streamUrl));
    final countries = [first.country];
    for (var i = 1; i < 5; i++) {
      countries.add((await q.fetchNextRound()).country);
    }
    expect(countries, DistractorService.generateDailyCountries(date));
  });

  test('Tüm yayınlar bozukken klasik tur doğrulanmamış yedeği döndürmez',
      () async {
    final q = StationQueueService(
        mode: GameMode.classic,
        radioBrowser: _Directory(),
        validator: _Probe()..available = false);
    addTearDown(q.dispose);
    await expectLater(q.fetchNextRound(), throwsStateError);
  });

  test('Aynı günlük sonuç ikinci kez yazıldığında toplam oyun artmaz',
      () async {
    SharedPreferences.setMockInitialValues({});
    final store = StorageService();
    for (final score in [700, 900]) {
      await store.recordGameFinished(
          mode: GameMode.daily, results: [], totalPoints: score, now: date);
    }
    final stats = await store.loadStats(now: date);
    expect(stats.totalGamesPlayed, 1);
    expect(stats.dailyStreak, 1);
    expect(stats.todayDaily?.totalPoints, 700);
  });
}
