import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:radyo_avcisi/data/countries.dart';
import 'package:radyo_avcisi/data/fallback_stations.dart';
import 'package:radyo_avcisi/data/passport_badges.dart';
import 'package:radyo_avcisi/models/game_models.dart';
import 'package:radyo_avcisi/models/station_item.dart';
import 'package:radyo_avcisi/screens/atlas_page.dart';
import 'package:radyo_avcisi/screens/discover_page.dart';
import 'package:radyo_avcisi/screens/feedback_sheet.dart';
import 'package:radyo_avcisi/screens/profile_screen.dart';
import 'package:radyo_avcisi/screens/summary_screen.dart';
import 'package:radyo_avcisi/services/global_audio_service.dart';
import 'package:radyo_avcisi/services/league_service.dart';
import 'package:radyo_avcisi/services/library_service.dart';
import 'package:radyo_avcisi/services/radio_audio_controller.dart';
import 'package:radyo_avcisi/services/storage_service.dart';
import 'package:radyo_avcisi/theme/app_theme.dart';
import 'package:radyo_avcisi/widgets/choice_grid.dart';
import 'package:radyo_avcisi/widgets/radio_player_card.dart';
import 'package:radyo_avcisi/widgets/world_map_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resolveExplorerRank resolves all 6 tiers accurately', () {
    expect(resolveExplorerRank(0).title, 'Frekans Çırağı');
    expect(resolveExplorerRank(0).remainingToNext(0), 3);
    expect(resolveExplorerRank(3).title, 'Kısa Dalga Gezgini');
    expect(resolveExplorerRank(9).remainingToNext(9), 1);
    expect(resolveExplorerRank(10).title, 'Kıta Kaşifi');
    expect(resolveExplorerRank(20).title, 'Küresel Dinleyici');
    expect(resolveExplorerRank(35).title, 'Radyo Ustası');
    expect(resolveExplorerRank(50).title, 'Dünya Elçisi');
    expect(resolveExplorerRank(55).remainingToNext(55), isNull);
  });

  test('evaluatePassportBadges unlocks milestones across listening, favorites, and continents', () async {
    SharedPreferences.setMockInitialValues({});
    final lib = LibraryService();
    await lib.load();

    Map<String, PassportBadge> byId() => {
      for (final b in evaluatePassportBadges(lib)) b.id: b,
    };

    expect(byId().values.every((b) => !b.unlocked), isTrue);

    // 1. First listen
    await lib.recordListening(StationItem.fromVerified(kFallbackStations.first));
    expect(byId()['first_wave']!.unlocked, isTrue);

    // 2. 3 favorites
    for (final s in kFallbackStations.take(3)) {
      await lib.toggleFavorite(StationItem.fromVerified(s));
    }
    expect(byId()['collector']!.unlocked, isTrue);

    // 3. Regional & 6-continent discovery
    for (final code in [
      'FR', 'DE', 'GB', 'IT', 'ES', // Europe (5)
      'JP', 'KR', 'AU',             // Asia + Oceania (3)
      'US', 'CA', 'BR',             // Americas (3)
      'ZA',                         // Africa (completes 6 continents)
    ]) {
      await lib.recordChallengeDiscovery(code);
    }

    final finalBadges = byId();
    expect(finalBadges['europe_tour']!.unlocked, isTrue);
    expect(finalBadges['asia_pacific']!.unlocked, isTrue);
    expect(finalBadges['americas']!.unlocked, isTrue);
    expect(finalBadges['four_continents']!.unlocked, isTrue);
    expect(finalBadges['sharp_ear']!.unlocked, isTrue);
    expect(finalBadges['six_continents']!.unlocked, isTrue);
  });

  test('StationItem.fromNowPlaying preserves uuid, countryCode, language, and tags', () {
    const orig = StationItem(
      stationUuid: 'uuid-fip-42',
      name: 'FIP',
      streamUrl: 'https://icecast.radiofrance.fr/fip-midfi.mp3',
      countryCode: 'FR',
      countryName: 'Fransa',
      state: 'Paris',
      language: 'french',
      tags: ['jazz', 'eclectic'],
      isSpoken: false,
    );
    final roundTrip = StationItem.fromNowPlaying(orig.toNowPlaying());
    expect(roundTrip.stationUuid, 'uuid-fip-42');
    expect(roundTrip.countryCode, 'FR');
    expect(roundTrip.countryName, 'Fransa');
    expect(roundTrip.language, 'french');
    expect(roundTrip.tags, ['jazz', 'eclectic']);
  });

  test('GlobalAudioController.sleepPreset tracks selected duration', () {
    final ctrl = GlobalAudioController();
    addTearDown(ctrl.dispose);

    expect(ctrl.sleepPreset, isNull);
    ctrl.setSleepTimer(const Duration(minutes: 30));
    expect(ctrl.sleepPreset, const Duration(minutes: 30));
    ctrl.setSleepTimer(null);
    expect(ctrl.sleepPreset, isNull);
  });

  for (final themeEntry in [
    (name: 'dark', theme: AppTheme.buildDarkTheme()),
    (name: 'light', theme: AppTheme.buildLightTheme()),
  ]) {
    testWidgets('SummaryScreen renders and toggles favorites in ${themeEntry.name} theme', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final lib = LibraryService();
      await lib.load();
      addTearDown(lib.dispose);

      final station = kFallbackStations.first;
      final country = findCountryByCode('FR')!;
      final results = [
        RoundResult(
          roundNumber: 1,
          station: station,
          correctCountry: country,
          guessedCountry: country,
          isCorrect: true,
          timeRemaining: 14,
          usedHint: false,
          points: 880,
        ),
      ];
      const stats = PlayerStats(
        dailyStreak: 2,
        bestDailyStreak: 2,
        bestClassicScore: 880,
        bestMapScore: 0,
        bestEndlessStreak: 0,
        totalGamesPlayed: 1,
        totalRoundsPlayed: 1,
        totalCorrectGuesses: 1,
        volume: 0.8,
        hapticsEnabled: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: SummaryScreen(
            mode: GameMode.classic,
            results: results,
            totalPoints: 880,
            updatedStats: stats,
            library: lib,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Favorilere ekle'));
      await tester.tap(find.byTooltip('Favorilere ekle'));
      await tester.pumpAndSettle();
      expect(lib.isFavorite(station.streamUrl), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FeedbackSheet, ChoiceGrid, and RadioPlayerCard render cleanly in ${themeEntry.name} theme', (
      tester,
    ) async {
      final radioCtrl = RadioAudioController();
      addTearDown(radioCtrl.dispose);
      final choices = kCuratedCountries.take(4).toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  RadioPlayerCard(
                    audioController: radioCtrl,
                    timeRemaining: 15,
                    totalTime: 20,
                    dialSeed: 0.4,
                    hintUsed: false,
                    hintText: 'Kıta: Avrupa',
                    canInteract: true,
                    timeExpired: false,
                    extendedTime: false,
                    onUseHint: () {},
                    onExtendTime: () {},
                    onSkipBroken: () {},
                    onTogglePlayPause: () {},
                  ),
                  ChoiceGrid(
                    choices: choices,
                    selectedCountry: choices.first,
                    correctCountry: choices[1],
                    revealed: true,
                    enabled: false,
                    onSelect: (_) {},
                  ),
                  const FeedbackSheet(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Beta Geri Bildirimi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('WorldMapPicker renders in ${themeEntry.name} theme and disposes cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: Scaffold(
            body: WorldMapPicker(
              revealed: false,
              enabled: true,
              onSubmitGuess: (_, __) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('OpenStreetMap'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfilePassportScreen shows rank & Keşif Rozetleri in ${themeEntry.name} theme', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final audio = GlobalAudioController();
      final lib = LibraryService();
      await lib.load();
      addTearDown(audio.dispose);
      addTearDown(lib.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: ProfilePassportScreen(
            user: null,
            audioController: audio,
            library: lib,
            league: LeagueService(
              baseUrl: 'https://worker.example.test',
              tokenProvider: ({bool forceRefresh = false}) async => null,
            ),
            storage: StorageService(),
            onLogout: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Frekans Çırağı'), findsOneWidget);
      expect(find.textContaining('Keşif Rozetleri'), findsOneWidget);
      expect(find.text('İlk Frekans'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DiscoverPage shows Sürpriz Frekans and AtlasPage shows Rastgele ülke in ${themeEntry.name} theme', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final audio = GlobalAudioController();
      final lib = LibraryService();
      await lib.load();
      addTearDown(audio.dispose);
      addTearDown(lib.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: Scaffold(
            body: DiscoverPage(
              audioController: audio,
              library: lib,
              onOpenChallenge: () {},
              onOpenProfile: () {},
              onSelectLanguage: (_) {},
              onOpenAtlas: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sürpriz Frekans'), findsOneWidget);
      expect(find.textContaining('Frekans Çırağı'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: Scaffold(
            body: AtlasPage(audioController: audio, library: lib),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Rastgele ülke'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }
}
