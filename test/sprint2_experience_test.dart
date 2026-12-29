import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:radyo_avcisi/models/station_item.dart';
import 'package:radyo_avcisi/screens/atlas_page.dart';
import 'package:radyo_avcisi/screens/discover_page.dart';
import 'package:radyo_avcisi/screens/profile_screen.dart';
import 'package:radyo_avcisi/screens/settings_screen.dart';
import 'package:radyo_avcisi/services/global_audio_service.dart';
import 'package:radyo_avcisi/services/league_service.dart';
import 'package:radyo_avcisi/services/library_service.dart';
import 'package:radyo_avcisi/services/storage_service.dart';
import 'package:radyo_avcisi/services/theme_controller.dart';
import 'package:radyo_avcisi/theme/app_theme.dart';
import 'package:radyo_avcisi/utils/solar_terminator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'LibraryService persists favorites, deduplicates history, stamps passport, and survives resetStats',
    () async {
      SharedPreferences.setMockInitialValues({
        'total_games_played': 9,
        'best_classic_score': 4200,
      });
      final lib = LibraryService();
      await lib.load();

      const s1 = StationItem(
        stationUuid: 'u-tr-1',
        name: 'Boğaziçi FM',
        streamUrl: 'https://example.test/tr1.mp3',
        countryCode: 'TR',
        countryName: 'Türkiye',
        language: 'Türkçe',
      );
      const s2 = StationItem(
        stationUuid: 'u-jp-1',
        name: 'Shibuya Air',
        streamUrl: 'https://example.test/jp1.mp3',
        countryCode: 'JP',
        countryName: 'Japonya',
        language: 'Japonca',
      );

      expect(await lib.toggleFavorite(s1), isTrue);
      expect(lib.isFavorite(s1.streamUrl), isTrue);
      await lib.recordListening(s1);
      await lib.recordListening(s2);
      await lib.recordListening(s1); // Tekrar dinleme en üste taşınmalı.
      await lib.recordChallengeDiscovery('DE', stationName: 'Berlin Radio');

      expect(lib.history.map((e) => e.streamUrl).toList(), [
        s1.streamUrl,
        s2.streamUrl,
      ]);
      expect(lib.discoveredCount, 3);
      expect(lib.isCountryDiscovered('TR'), isTrue);
      expect(lib.isCountryDiscovered('JP'), isTrue);
      expect(lib.stamps['DE']?.source, 'challenge');

      // Pratik istatistik sıfırlaması kütüphaneyi ve pasaportu silmemeli.
      await StorageService().resetStats();

      final reloaded = LibraryService();
      await reloaded.load();
      expect(reloaded.favorites.length, 1);
      expect(reloaded.favorites.first.name, 'Boğaziçi FM');
      expect(reloaded.history.length, 2);
      expect(reloaded.discoveredCount, 3);

      expect(await reloaded.toggleFavorite(s1), isFalse);
      expect(reloaded.favorites, isEmpty);
    },
  );

  test('ThemeController persists dark, light, and system modes', () async {
    SharedPreferences.setMockInitialValues({});
    final ctrl = ThemeController();
    await ctrl.load();
    expect(ctrl.mode, ThemeMode.dark);

    await ctrl.setMode(ThemeMode.light);
    expect(ctrl.mode, ThemeMode.light);

    final reloaded = ThemeController();
    await reloaded.load();
    expect(reloaded.mode, ThemeMode.light);

    await reloaded.setMode(ThemeMode.system);
    final reloadedSystem = ThemeController();
    await reloadedSystem.load();
    expect(reloadedSystem.mode, ThemeMode.system);
  });

  test('computeNightPolygon and formatApproxLocalTime produce valid values', () {
    final solstice = DateTime.utc(2026, 6, 21, 12, 0);
    final poly = computeNightPolygon(solstice);
    expect(poly.length, greaterThan(50));
    for (final pt in poly) {
      expect(pt.latitude, inInclusiveRange(-85.0, 85.0));
      expect(pt.longitude, inInclusiveRange(-180.0, 180.0));
    }

    expect(formatApproxLocalTime(0, DateTime.utc(2026, 12, 29, 10, 30)), '10:30');
    expect(formatApproxLocalTime(45, DateTime.utc(2026, 12, 29, 10, 0)), '13:00');
    expect(formatApproxLocalTime(-75, DateTime.utc(2026, 12, 29, 2, 15)), '21:15');
  });

  test('LeagueService favorites endpoints call /radioFavorites with action payloads', () async {
    final bodies = <Map<String, dynamic>>[];
    final client = MockClient((req) async {
      expect(req.url.path, '/radioFavorites');
      final raw = jsonDecode(req.body) as Map<String, dynamic>;
      final body = (raw['data'] as Map<String, dynamic>?) ?? raw;
      bodies.add(body);
      if (body['action'] == 'list') {
        return http.Response(
          jsonEncode({
            'data': {
              'items': [
                {
                  'stationUuid': 'u-1',
                  'name': 'Test FM',
                  'streamUrl': 'https://example.test/live.mp3',
                  'countryCode': 'TR',
                },
              ],
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'data': {'ok': true}}), 200);
    });

    final league = LeagueService(
      client: client,
      baseUrl: 'https://worker.example.test',
      tokenProvider: ({bool forceRefresh = false}) async => 'tok',
    );

    final items = await league.listFavorites();
    expect(items.length, 1);
    expect(items.first['stationUuid'], 'u-1');

    await league.addFavorite({
      'stationUuid': 'u-2',
      'name': 'Atlas FM',
      'streamUrl': 'https://example.test/atlas.mp3',
      'countryCode': 'FR',
    });
    await league.removeFavorite('u-2');

    expect(bodies.map((b) => b['action']).toList(), ['list', 'add', 'remove']);
    expect(bodies[2]['stationUuid'], 'u-2');
  });

  for (final themeEntry in [
    (name: 'dark', theme: AppTheme.buildDarkTheme()),
    (name: 'light', theme: AppTheme.buildLightTheme()),
  ]) {
    testWidgets('DiscoverPage renders cleanly in ${themeEntry.name} theme', (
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
      expect(find.text('ZONARA STÜDYO'), findsOneWidget);
      expect(find.text('Dünyayı canlı dinle'), findsOneWidget);
      expect(find.textContaining('0/'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AtlasPage renders attribution and disposes in ${themeEntry.name} theme', (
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
            body: AtlasPage(audioController: audio, library: lib),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('OpenStreetMap'), findsOneWidget);
      expect(find.textContaining('CARTO'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfilePassportScreen renders cleanly in ${themeEntry.name} theme', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final audio = GlobalAudioController();
      final lib = LibraryService();
      await lib.load();
      await lib.recordChallengeDiscovery('TR', stationName: 'Ankara FM');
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
      expect(find.text('Dünya Ses Pasaportu'), findsOneWidget);
      expect(find.textContaining('Türkiye'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen switches theme mode in ${themeEntry.name} theme', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      PackageInfo.setMockInitialValues(
        appName: 'Zonara',
        packageName: 'com.radyoavcisi.radyo_avcisi',
        version: '2.1.0',
        buildNumber: '7',
        buildSignature: '',
      );
      final themeCtrl = ThemeController(initialMode: ThemeMode.dark);
      final audio = GlobalAudioController();
      addTearDown(themeCtrl.dispose);
      addTearDown(audio.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeEntry.theme,
          home: SettingsScreen(
            themeController: themeCtrl,
            audioController: audio,
            league: LeagueService(
              baseUrl: 'https://worker.example.test',
              tokenProvider: ({bool forceRefresh = false}) async => null,
            ),
            storage: StorageService(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Açık'));
      await tester.pumpAndSettle();
      expect(themeCtrl.mode, ThemeMode.light);
      await tester.scrollUntilVisible(
        find.text('Zonara 2.1.0 (7)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Zonara 2.1.0 (7)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
