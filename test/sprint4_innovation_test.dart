import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:radyo_avcisi/core/app_strings.dart';
import 'package:radyo_avcisi/data/curated_picks.dart';
import 'package:radyo_avcisi/data/fallback_stations.dart';
import 'package:radyo_avcisi/data/passport_badges.dart';
import 'package:radyo_avcisi/main.dart';
import 'package:radyo_avcisi/models/station_item.dart';
import 'package:radyo_avcisi/screens/discover_page.dart';
import 'package:radyo_avcisi/screens/profile_screen.dart';
import 'package:radyo_avcisi/services/global_audio_service.dart';
import 'package:radyo_avcisi/services/league_service.dart';
import 'package:radyo_avcisi/services/library_service.dart';
import 'package:radyo_avcisi/services/locale_controller.dart';
import 'package:radyo_avcisi/services/storage_service.dart';
import 'package:radyo_avcisi/theme/app_theme.dart';
import 'package:radyo_avcisi/utils/solar_terminator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SavedTrack derives stable ID, strips non-HTTPS streamUrl, and builds search URIs', () {
    const station = NowPlayingStation(
      name: 'FIP — Radio France',
      streamUrl: 'http://insecure.example.test/stream.mp3',
      countryLabel: 'Fransa',
      subtitle: 'Paris',
      countryCode: 'FR',
    );
    final t1 = SavedTrack.fromNowPlaying(
      title: 'Miles Davis - Blue in Green',
      station: station,
      capturedAt: 1000,
    );
    final t2 = SavedTrack.fromNowPlaying(
      title: '  miles davis - blue in green ',
      station: station,
      capturedAt: 2000,
    );
    expect(t1.trackId, t2.trackId);
    expect(t1.trackId, startsWith('tk-'));
    expect(t1.toCloudPayload()['streamUrl'], '');
    expect(
      t1.youtubeMusicSearchUri.toString(),
      'https://music.youtube.com/search?q=Miles+Davis+-+Blue+in+Green',
    );
    expect(t1.spotifySearchUri.host, 'open.spotify.com');
    expect(t1.spotifySearchUri.pathSegments.first, 'search');
    expect(
      t1.spotifySearchUri.pathSegments.last,
      'Miles Davis - Blue in Green',
    );
  });

  test('LibraryService persists Trackbook, survives resetStats, and merges cloud passport & tracks', () async {
    SharedPreferences.setMockInitialValues({'best_classic_score': 3000});
    final lib = LibraryService();
    await lib.load();

    final frStation = StationItem.fromVerified(kFallbackStations.first);
    await lib.recordListening(frStation);

    final track = SavedTrack(
      trackId: SavedTrack.deriveTrackId('Nujabes - Feather', 'Retroko Tokyo'),
      title: 'Nujabes - Feather',
      stationName: 'Retroko Tokyo',
      streamUrl: 'https://radio.retroko.com/listen/retroko/radio.mp3',
      countryCode: 'JP',
      countryName: 'Japonya',
      capturedAt: 12000,
    );
    expect(await lib.toggleSavedTrack(track), isTrue);
    expect(lib.isTrackSaved('Nujabes - Feather', 'Retroko Tokyo'), isTrue);

    await StorageService().resetStats();
    final reloaded = LibraryService();
    await reloaded.load();
    expect(reloaded.savedTracks.length, 1);
    expect(reloaded.discoveredCount, 1);

    final pushedPaths = <String>[];
    final pushedPayloads = <Map<String, dynamic>>[];
    final mockClient = MockClient((req) async {
      final raw = jsonDecode(req.body) as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(
        (raw['data'] as Map?) ?? raw,
      );
      if (req.url.path == '/radioPassport') {
        if (data['action'] == 'list') {
          return http.Response(
            jsonEncode({
              'data': {
                'items': [
                  {
                    'countryCode': 'JP',
                    'firstDiscoveredMs': 500,
                    'discoverCount': 3,
                    'source': 'challenge',
                    'stationName': 'Retroko Tokyo',
                  },
                  {
                    'countryCode': 'FR',
                    'firstDiscoveredMs': 9999999999999,
                    'discoverCount': 1,
                    'source': 'listen',
                    'stationName': '',
                  },
                ],
              },
            }),
            200,
          );
        }
        pushedPaths.add('/radioPassport');
        pushedPayloads.add(data);
        return http.Response(jsonEncode({'data': {'saved': 1}}), 200);
      }
      if (req.url.path == '/radioTracks') {
        if (data['action'] == 'list') {
          return http.Response(
            jsonEncode({
              'data': {
                'items': [
                  {
                    'trackId': 'tk-cloud-1',
                    'title': 'Daft Punk - Voyager',
                    'stationName': 'FIP',
                    'streamUrl': 'https://icecast.radiofrance.fr/fip-midfi.mp3',
                    'countryCode': 'FR',
                    'countryName': 'France',
                    'capturedAt': 25000,
                  },
                ],
              },
            }),
            200,
          );
        }
        pushedPaths.add('/radioTracks');
        pushedPayloads.add(data);
        return http.Response(jsonEncode({'data': {'saved': true}}), 200);
      }
      return http.Response('{}', 404);
    });

    final league = LeagueService(
      client: mockClient,
      baseUrl: 'https://worker.example.test',
      tokenProvider: ({bool forceRefresh = false}) async => 'tok',
    );

    await reloaded.syncPassportWithCloud(league);
    await reloaded.syncTracksWithCloud(league);

    expect(reloaded.discoveredCount, 2);
    expect(reloaded.isCountryDiscovered('JP'), isTrue);
    expect(reloaded.stamps['JP']?.source, 'challenge');
    expect(reloaded.stamps['JP']?.discoverCount, 3);
    expect(reloaded.stamps['FR']?.stationName, frStation.name);
    expect(pushedPaths, contains('/radioPassport'));
    expect(pushedPaths, contains('/radioTracks'));

    expect(reloaded.savedTracks.length, 2);
    expect(reloaded.savedTracks.first.trackId, 'tk-cloud-1');
  });

  test('LocaleController persists choice and evaluates platform fallback correctly', () async {
    SharedPreferences.setMockInitialValues({});
    final ctrl = LocaleController();
    await ctrl.load();
    expect(ctrl.language, AppLanguage.system);
    expect(ctrl.isEnglishFor(const Locale('tr', 'TR')), isFalse);
    expect(ctrl.isEnglishFor(const Locale('en', 'US')), isTrue);
    expect(ctrl.isEnglishFor(const Locale('de', 'DE')), isTrue);

    await ctrl.setLanguage(AppLanguage.tr);
    expect(ctrl.isEnglishFor(const Locale('en', 'US')), isFalse);

    await ctrl.setLanguage(AppLanguage.en);
    final reloaded = LocaleController();
    await reloaded.load();
    expect(reloaded.language, AppLanguage.en);
    expect(reloaded.isEnglishFor(const Locale('tr', 'TR')), isTrue);
  });

  test('approxLocalHour, classifySolarBand, and buildSunFollowingPicks cover global windows', () {
    final utc = DateTime.utc(2026, 6, 15, 12, 0);
    expect(approxLocalHour(0, utc), 12);
    expect(approxLocalHour(135, utc), 21); // 21:00 -> night
    expect(approxLocalHour(-75, utc), 7); // 07:00 -> morning
    expect(classifySolarBand(0, utc), SolarBand.daytime);
    expect(classifySolarBand(90, utc), SolarBand.golden); // 18:00
    expect(classifySolarBand(-75, utc), SolarBand.morning); // 07:00
    expect(classifySolarBand(135, utc), SolarBand.night); // 21:00

    final all = buildSunFollowingPicks(utcNow: utc);
    expect(all.length, greaterThanOrEqualTo(15));
    expect(
      all.map((p) => p.station.countryCode).toSet(),
      containsAll(['JP', 'KR', 'AU', 'BR', 'AR', 'MX', 'IT', 'GR']),
    );
    final golden = buildSunFollowingPicks(utcNow: utc, filter: SolarBand.golden);
    for (final pick in golden) {
      expect(pick.solarBand(utc), SolarBand.golden);
    }
  });

  test('resolveExplorerRank and evaluatePassportBadges support English labels', () async {
    expect(resolveExplorerRank(0, isEn: true).title, 'Frequency Apprentice');
    expect(resolveExplorerRank(3, isEn: true).title, 'Shortwave Traveler');
    expect(resolveExplorerRank(10, isEn: true).title, 'Continental Explorer');
    expect(resolveExplorerRank(20, isEn: true).title, 'Global Listener');
    expect(resolveExplorerRank(35, isEn: true).title, 'Zonara Master');
    expect(resolveExplorerRank(50, isEn: true).title, 'World Envoy');

    SharedPreferences.setMockInitialValues({});
    final lib = LibraryService();
    await lib.load();
    final badges = evaluatePassportBadges(lib, isEn: true);
    expect(badges.first.title, 'First Signal');
    expect(badges.last.title, 'Six Continents');
  });

  testWidgets('RadyoAvcisiApp auto-starts in English on en_US locale and switches live to Turkish and back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Zonara',
      packageName: 'com.radyoavcisi.radyo_avcisi',
      version: '2.2.0',
      buildNumber: '8',
      buildSignature: '',
    );

    await tester.pumpWidget(const RadyoAvcisiApp());
    await tester.pumpAndSettle();

    expect(find.text('Explore the app'), findsOneWidget);
    await tester.tap(find.text('Explore the app'));
    await tester.pumpAndSettle();
    expect(find.text('Listen to the world live'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('Türkçe'));
    await tester.pumpAndSettle();
    expect(find.text('Dil seçimi'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Listen to the world live'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  for (final themeEntry in [
    (name: 'dark', theme: AppTheme.buildDarkTheme()),
    (name: 'light', theme: AppTheme.buildLightTheme()),
  ]) {
    testWidgets('DiscoverPage solar filter chips work in ${themeEntry.name} theme', (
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
          home: ZonaraLocaleScope(
            strings: AppStrings.en,
            child: Scaffold(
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
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('All'), findsOneWidget);
      expect(find.text('🌅 Morning'), findsOneWidget);
      expect(find.text('🌙 Night'), findsOneWidget);

      await tester.tap(find.text('🌙 Night'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final localeEntry in [
    (name: 'TR', strings: AppStrings.tr, heading: 'Yakalanan Şarkılar · 1', empty: 'Yakalanan Şarkılar · 0'),
    (name: 'EN', strings: AppStrings.en, heading: 'Captured Tracks · 1', empty: 'Captured Tracks · 0'),
  ]) {
    testWidgets('ProfilePassportScreen lists and removes saved tracks in ${localeEntry.name}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final audio = GlobalAudioController();
      final lib = LibraryService();
      await lib.load();
      addTearDown(audio.dispose);
      addTearDown(lib.dispose);

      await lib.toggleSavedTrack(
        const SavedTrack(
          trackId: 'tk-demo-1',
          title: 'Khruangbin - Time (You and I)',
          stationName: 'FIP',
          streamUrl: 'https://icecast.radiofrance.fr/fip-midfi.mp3',
          countryCode: 'FR',
          countryName: 'Fransa',
          capturedAt: 1735500000000,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildDarkTheme(),
          home: ZonaraLocaleScope(
            strings: localeEntry.strings,
            child: ProfilePassportScreen(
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
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Khruangbin - Time (You and I)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(localeEntry.heading), findsOneWidget);
      expect(find.text('YouTube Music'), findsOneWidget);
      expect(find.text('Spotify'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text(localeEntry.empty), findsOneWidget);
      expect(lib.savedTracks, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
