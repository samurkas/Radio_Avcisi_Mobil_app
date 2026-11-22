import 'package:flutter_test/flutter_test.dart';
import 'package:radyo_avcisi/data/countries.dart';
import 'package:radyo_avcisi/data/fallback_stations.dart';
import 'package:radyo_avcisi/data/language_labels.dart';
import 'package:radyo_avcisi/models/game_models.dart';
import 'package:radyo_avcisi/services/distractor_service.dart';
import 'package:radyo_avcisi/services/radio_browser_service.dart';
import 'package:radyo_avcisi/services/scoring_service.dart';
import 'package:radyo_avcisi/services/stream_validator_service.dart';

void main() {
  group('Faz 1 — Ülke Havuzu, Fallback ve Günlük PRNG', () {
    test('60 benzersiz ülke ve HTTPS fallback listesi doğrulanmalı', () {
      expect(kCuratedCountries.length, 60);
      expect(kCuratedCountries.map((e) => e.code).toSet().length, 60);

      for (final station in kFallbackStations) {
        expect(station.streamUrl.startsWith('https://'), isTrue);
        expect(findCountryByCode(station.countryCode), isNotNull);
      }
    });

    test('Günlük Av aynı tarihte her zaman aynı 5 ülkeyi üretmeli', () {
      final date = DateTime(2026, 11, 23);
      final a = DistractorService.generateDailyCountries(date);
      final b = DistractorService.generateDailyCountries(date);

      expect(a.length, 5);
      expect(a.map((e) => e.code).toList(), b.map((e) => e.code).toList());
    });

    test('Akıllı 4 şık üretimi en az 1 aynı kıta çeldiricisi içermeli', () {
      for (final country in kCuratedCountries) {
        final choices = DistractorService.buildFourChoices(
          correctCountry: country,
          seededRandom: SeededRandom(12345),
        );
        expect(choices.length, 4);
        expect(choices.toSet().length, 4);
        expect(choices.contains(country), isTrue);

        final sameContinent = choices
            .where((c) => c != country && c.continent == country.continent)
            .length;
        expect(sameContinent, greaterThanOrEqualTo(1));
      }
    });
  });

  group('Faz 2 — İstasyon ve Akış Filtreleri', () {
    test('Yalnızca HTTPS ve doğrudan ses akışları geçmeli', () {
      expect(
        RadioBrowserService.isCandidateStationEligible({
          'url_resolved': 'https://example.com/live.mp3',
          'codec': 'MP3',
          'lastcheckok': 1,
        }),
        isTrue,
      );
      expect(
        RadioBrowserService.isCandidateStationEligible({
          'url_resolved': 'http://example.com/live.mp3',
          'codec': 'MP3',
          'lastcheckok': 1,
        }),
        isFalse,
      );
      expect(
        RadioBrowserService.isCandidateStationEligible({
          'url_resolved': 'https://example.com/playlist.m3u8',
          'codec': 'AAC',
          'lastcheckok': 1,
        }),
        isFalse,
      );
    });

    test('Audio Content-Type kontrolü doğru çalışmalı', () {
      expect(StreamValidatorService.isAudioContentType('audio/mpeg'), isTrue);
      expect(StreamValidatorService.isAudioContentType('audio/aacp'), isTrue);
      expect(StreamValidatorService.isAudioContentType('text/html'), isFalse);
    });
  });

  group('Faz 4 & 5 — Puanlama, Dil Çevirisi ve Paylaşım Özeti', () {
    test('4 şıklı puan formülü ve ek süre hız bonusu koruması doğru çalışmalı', () {
      expect(
        ScoringService.calculateChoiceScore(isCorrect: false, timeRemaining: 15),
        0,
      );
      expect(
        ScoringService.calculateChoiceScore(isCorrect: true, timeRemaining: 20),
        1000,
      );
      expect(
        ScoringService.calculateChoiceScore(
          isCorrect: true,
          timeRemaining: 10,
          usedHint: true,
        ),
        550,
      );
      expect(
        ScoringService.calculateChoiceScore(
          isCorrect: true,
          timeRemaining: 9,
          extendedTime: true,
        ),
        600,
      );
    });

    test('Dil etiketleri Türkçeye düzgün çevrilmeli', () {
      expect(localizeLanguageTr('french'), 'Fransızca');
      expect(localizeLanguageTr('german, english'), 'Almanca, İngilizce');
      expect(localizeLanguageTr(''), '');
    });

    test('Haversine mesafesi ve harita puanı doğru hesaplanmalı', () {
      final dist = ScoringService.haversineDistanceKm(
        41.0082,
        28.9784,
        39.9334,
        32.8597,
      );
      expect(dist, inInclusiveRange(330, 370));
      expect(
        ScoringService.calculateMapScore(
          distanceKm: 0,
          exactCountryMatch: true,
        ),
        1000,
      );
      expect(
        ScoringService.calculateMapScore(
          distanceKm: 2000,
          exactCountryMatch: false,
        ),
        closeTo(368, 2),
      );
    });

    test('Wordle tarzı paylaşım metni doğru formatlanmalı', () {
      final station = kFallbackStations.first;
      final country = findCountryByCode('FR')!;
      final results = [
        RoundResult(
          roundNumber: 1,
          station: station,
          correctCountry: country,
          guessedCountry: country,
          isCorrect: true,
          timeRemaining: 15,
          usedHint: false,
          points: 900,
        ),
        RoundResult(
          roundNumber: 2,
          station: station,
          correctCountry: country,
          guessedCountry: null,
          isCorrect: false,
          timeRemaining: 0,
          usedHint: false,
          points: 0,
        ),
      ];

      final text = ScoringService.buildShareSummary(
        mode: GameMode.daily,
        results: results,
        totalPoints: 4150,
        challengeNumber: 12,
        dailyStreak: 4,
      );

      expect(text, contains('Günlük Av #12'));
      expect(text, contains('🟢🔴 | 4.150 Puan'));
      expect(text, contains('🔥 Seri: 4 Gün'));
    });
  });
}
