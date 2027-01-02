import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radyo_avcisi/core/app_strings.dart';
import 'package:radyo_avcisi/data/countries.dart';
import 'package:radyo_avcisi/models/game_models.dart';
import 'package:radyo_avcisi/models/station_item.dart';
import 'package:radyo_avcisi/screens/account_gate.dart';
import 'package:radyo_avcisi/screens/feedback_sheet.dart';
import 'package:radyo_avcisi/screens/home_screen.dart';
import 'package:radyo_avcisi/screens/profile_screen.dart';
import 'package:radyo_avcisi/screens/settings_screen.dart';
import 'package:radyo_avcisi/screens/summary_screen.dart';
import 'package:radyo_avcisi/services/global_audio_service.dart';
import 'package:radyo_avcisi/services/league_service.dart';
import 'package:radyo_avcisi/services/library_service.dart';
import 'package:radyo_avcisi/services/locale_controller.dart';
import 'package:radyo_avcisi/services/radio_audio_controller.dart';
import 'package:radyo_avcisi/services/scoring_service.dart';
import 'package:radyo_avcisi/services/storage_service.dart';
import 'package:radyo_avcisi/services/theme_controller.dart';
import 'package:radyo_avcisi/theme/app_theme.dart';
import 'package:radyo_avcisi/widgets/choice_grid.dart';
import 'package:radyo_avcisi/widgets/frequency_visualizer.dart';
import 'package:radyo_avcisi/widgets/radio_player_card.dart';
import 'package:radyo_avcisi/widgets/round_reveal_card.dart';
import 'package:radyo_avcisi/widgets/studio.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapNarrow(
    Widget child, {
    required bool isEn,
    bool dark = true,
  }) {
    return MaterialApp(
      theme: AppTheme.buildLightTheme(),
      darkTheme: AppTheme.buildDarkTheme(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          textScaler: TextScaler.linear(1.2),
        ),
        child: ZonaraLocaleScope(
          strings: isEn ? AppStrings.en : AppStrings.tr,
          child: child,
        ),
      ),
    );
  }

  test('static DM Sans weights 400..800 exist and are registered in pubspec', () {
    const weights = ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'];
    for (final w in weights) {
      final f = File('assets/fonts/DMSans-$w.ttf');
      expect(f.existsSync(), isTrue, reason: 'Missing ${f.path}');
    }
    expect(File('assets/fonts/DMSans.ttf').existsSync(), isFalse);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final w in ['400', '500', '600', '700', '800']) {
      expect(pubspec.contains('weight: $w'), isTrue);
    }
  });

  test('ScoringService.buildShareSummary localizes EN cleanly', () {
    final trCountry = findCountryByCode('TR')!;
    final station = VerifiedStation(
      stationUuid: 'u1',
      name: 'TRT FM',
      streamUrl: 'https://example.com/stream',
      countryCode: 'TR',
      state: 'Ankara',
      language: 'turkish',
      tags: const ['pop'],
      codec: 'MP3',
      bitrate: 128,
      lat: trCountry.lat,
      lng: trCountry.lng,
    );
    final result = RoundResult(
      roundNumber: 1,
      station: station,
      correctCountry: trCountry,
      guessedCountry: trCountry,
      isCorrect: true,
      timeRemaining: 12,
      usedHint: false,
      points: 1200,
    );
    final en = ScoringService.buildShareSummary(
      mode: GameMode.daily,
      results: [result],
      totalPoints: 1200,
      challengeNumber: 42,
      dailyStreak: 3,
      isEn: true,
    );
    expect(en, contains('Daily Hunt #42'));
    expect(en, contains('1,200 pts'));
    expect(en, contains('Streak: 3 Days'));
    expect(en, isNot(contains('Puan')));
    expect(en, isNot(contains('Günlük')));
  });

  testWidgets('StudioGlyph uses trophy icon for challenge, never sun', (tester) async {
    await tester.pumpWidget(
      wrapNarrow(
        const Scaffold(
          body: Row(
            children: [
              StudioGlyph(StudioTab.challenge, selected: false),
              StudioGlyph(StudioTab.challenge, selected: true),
            ],
          ),
        ),
        isEn: false,
      ),
    );
    expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
    expect(find.byIcon(Icons.wb_sunny_rounded), findsNothing);
  });

  testWidgets('AccountGate renders without overflow at 360x780 @ 1.2x', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final dark in [true, false]) {
      for (final isEn in [false, true]) {
        await tester.pumpWidget(
          wrapNarrow(
            const AccountGate(configured: false),
            isEn: isEn,
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('HomeScreen all tabs fit without overflow at 360x780 @ 1.2x', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final audio = GlobalAudioController();
    final lib = LibraryService();
    final theme = ThemeController();
    final locale = LocaleController();
    addTearDown(() {
      audio.dispose();
      lib.dispose();
      theme.dispose();
      locale.dispose();
    });

    await tester.pumpWidget(
      wrapNarrow(
        HomeScreen(
          audioController: audio,
          libraryService: lib,
          themeController: theme,
          localeController: locale,
          onLogout: () async {},
        ),
        isEn: false,
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final tab in ['Atlas', 'Diller', 'Yarışma']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      final ex = tester.takeException(); if (ex != null) fail("Overflow on tab $tab: $ex");
    }

    await tester.tap(find.text('Pratik'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Sıralama'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings, Help sheet, Feedback sheet, and Profile fit cleanly at 360x780 @ 1.2x', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final audio = GlobalAudioController();
    final lib = LibraryService();
    final theme = ThemeController();
    final locale = LocaleController();
    final league = LeagueService(baseUrl: '');
    final storage = StorageService();
    addTearDown(() {
      audio.dispose();
      lib.dispose();
      theme.dispose();
      locale.dispose();
    });

    await tester.pumpWidget(
      wrapNarrow(
        SettingsScreen(
          themeController: theme,
          localeController: locale,
          audioController: audio,
          league: league,
          storage: storage,
        ),
        isEn: false,
        dark: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Localized back tooltip
    expect(find.byTooltip('Geri'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Nasıl çalışır?'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Nasıl çalışır?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nasıl çalışır?'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(find.text('Tamam'))).pop();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      wrapNarrow(
        Scaffold(body: FeedbackSheet(league: league)),
        isEn: true,
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await lib.recordListening(
      const StationItem(
        stationUuid: 'st-1',
        name: 'BBC World Service',
        streamUrl: 'https://example.com/bbc',
        countryCode: 'GB',
        countryName: 'Birleşik Krallık',
        language: 'İngilizce',
      ),
    );
    await lib.toggleFavorite(
      const StationItem(
        stationUuid: 'st-1',
        name: 'BBC World Service',
        streamUrl: 'https://example.com/bbc',
        countryCode: 'GB',
        countryName: 'Birleşik Krallık',
        language: 'İngilizce',
      ),
    );
    await lib.toggleSavedTrack(
      const SavedTrack(
        trackId: 'tk-1',
        title: 'Midnight Signal',
        stationName: 'BBC World Service',
        countryCode: 'GB',
        capturedAt: 1735689600000,
      ),
    );

    await tester.pumpWidget(
      wrapNarrow(
        ProfilePassportScreen(
          user: null,
          audioController: audio,
          library: lib,
          league: league,
          storage: storage,
          onLogout: () async {},
        ),
        isEn: true,
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Offline Profile'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('English'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('English'), findsWidgets);
    expect(find.textContaining('İngilizce'), findsNothing);
    expect(find.text('Z'), findsNothing);
  });

  testWidgets('Gameplay widgets localize EN without Turkish leaks and do not overflow at 360x780 @ 1.2x', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final tr = findCountryByCode('TR')!;
    final jp = findCountryByCode('JP')!;
    final de = findCountryByCode('DE')!;
    final fr = findCountryByCode('FR')!;
    final station = VerifiedStation(
      stationUuid: 's1',
      name: 'NHK World',
      streamUrl: 'https://example.com/nhk',
      countryCode: 'JP',
      state: 'Tokyo',
      language: 'japanese',
      tags: const ['news'],
      codec: 'MP3',
      bitrate: 128,
      lat: jp.lat,
      lng: jp.lng,
    );
    final result = RoundResult(
      roundNumber: 1,
      station: station,
      correctCountry: jp,
      guessedCountry: jp,
      isCorrect: true,
      timeRemaining: 10,
      usedHint: false,
      points: 800,
    );
    final radioCtrl = RadioAudioController();
    addTearDown(radioCtrl.dispose);

    await tester.pumpWidget(
      wrapNarrow(
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const FrequencyVisualizer(
                isPlaying: false,
                isTuning: false,
                volume: 0.7,
                dialProgress: 0.5,
              ),
              const SizedBox(height: 12),
              RadioPlayerCard(
                audioController: radioCtrl,
                timeRemaining: 0,
                totalTime: 20,
                dialSeed: 0.4,
                hintUsed: false,
                hintText: null,
                canInteract: true,
                timeExpired: true,
                extendedTime: false,
                onUseHint: () {},
                onExtendTime: () {},
                onSkipBroken: () {},
                onTogglePlayPause: () {},
              ),
              const SizedBox(height: 12),
              ChoiceGrid(
                choices: [tr, jp, de, fr],
                selectedCountry: jp,
                correctCountry: jp,
                revealed: true,
                enabled: false,
                onSelect: (_) {},
              ),
              const SizedBox(height: 12),
              RoundRevealCard(
                result: result,
                isLastRound: false,
                onNext: () {},
              ),
            ],
          ),
        ),
        isEn: true,
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('PAUSED'), findsNWidgets(2));
    expect(find.text('+10s Listen'), findsOneWidget);
    expect(find.text('Switch Stream'), findsOneWidget);
    expect(find.text('Turkey'), findsOneWidget);
    expect(find.text('Option 1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('+800 pts'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('+800 pts'), findsOneWidget);
    expect(find.textContaining('Seçenek'), findsNothing);
    expect(find.textContaining('Yayın'), findsNothing);
    expect(find.textContaining('Süre doldu'), findsNothing);
    expect(find.textContaining('GİZLİ'), findsNothing);

    await tester.pumpWidget(
      wrapNarrow(
        SummaryScreen(
          mode: GameMode.daily,
          results: [result],
          totalPoints: 800,
          updatedStats: const PlayerStats(
            dailyStreak: 4,
            bestDailyStreak: 5,
            bestClassicScore: 3000,
            bestMapScore: 2500,
            bestEndlessStreak: 7,
            totalGamesPlayed: 3,
            totalRoundsPlayed: 15,
            totalCorrectGuesses: 12,
            volume: 0.8,
            hapticsEnabled: true,
          ),
        ),
        isEn: true,
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
    expect(find.textContaining('Daily Hunt'), findsWidgets);
    expect(find.textContaining('Streak: 4 Days'), findsOneWidget);
  });
}
