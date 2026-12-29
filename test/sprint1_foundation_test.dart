import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:radyo_avcisi/screens/account_gate.dart';
import 'package:radyo_avcisi/screens/feedback_sheet.dart';
import 'package:radyo_avcisi/services/global_audio_service.dart';
import 'package:radyo_avcisi/services/league_service.dart';
import 'package:radyo_avcisi/services/storage_service.dart';
import 'package:radyo_avcisi/services/stream_validator_service.dart';
import 'package:radyo_avcisi/theme/app_theme.dart';
import 'package:radyo_avcisi/widgets/frequency_visualizer.dart';
import 'package:radyo_avcisi/widgets/world_map_picker.dart';

class _SlowHeadersClient extends http.BaseClient {
  bool closed = false;
  late final _stream = StreamController<List<int>>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 2100));
    return http.StreamedResponse(
      _stream.stream,
      200,
      headers: {'content-type': 'audio/mpeg'},
    );
  }

  @override
  void close() {
    closed = true;
    unawaited(_stream.close());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('StorageService.resetStats preserves language, volume, and haptics', () async {
    SharedPreferences.setMockInitialValues({
      'radio_study_language': 'de',
      'audio_volume': 0.42,
      'haptics_enabled': false,
      'total_games_played': 7,
      'best_classic_score': 3500,
      'daily_streak': 4,
    });
    final store = StorageService();
    final after = await store.resetStats();
    final prefs = await SharedPreferences.getInstance();

    expect(after.totalGamesPlayed, 0);
    expect(after.bestClassicScore, 0);
    expect(after.dailyStreak, 0);
    expect(after.volume, closeTo(0.42, 0.001));
    expect(after.hapticsEnabled, isFalse);
    expect(prefs.getString('radio_study_language'), 'de');
  });

  test('StreamValidatorService handles elapsed >= 2000ms without throwing', () async {
    final client = _SlowHeadersClient();
    final probe = StreamValidatorService(openClient: () => client);
    expect(await probe.validateStream('https://example.test/live.mp3'), isFalse);
    expect(client.closed, isTrue);
  });

  test('LeagueService direct HTTPS client handles Bearer auth, 401 refresh, 429, rank, delete, and feedback', () async {
    final requests = <http.Request>[];
    int tokenCalls = 0;
    final mockClient = MockClient((req) async {
      requests.add(req);
      if (req.url.path == '/radioProfile') {
        if (req.headers['Authorization'] == 'Bearer stale') {
          return http.Response(
            jsonEncode({'error': {'status': 'UNAUTHENTICATED', 'message': 'expired'}}),
            401,
          );
        }
        return http.Response(jsonEncode({'data': {'name': 'Atlas_01'}}), 200);
      }
      if (req.url.path == '/radioBoard') {
        return http.Response(
          jsonEncode({
            'data': {
              'periodKey': 'd-2026-12-29',
              'rows': [],
              'mine': {
                'id': 'p1',
                'name': 'Atlas_01',
                'points': 4100,
                'correct': 5,
                'plays': 1,
                'me': true,
                'rank': 12,
              },
              'after': null,
            },
          }),
          200,
        );
      }
      if (req.url.path == '/radioDaily') {
        return http.Response(
          jsonEncode({
            'error': {'status': 'RESOURCE_EXHAUSTED', 'message': 'limit'},
          }),
          429,
        );
      }
      if (req.url.path == '/radioAccount') {
        return http.Response(jsonEncode({'data': {'deleted': true}}), 200);
      }
      if (req.url.path == '/radioFeedback') {
        expect(req.headers.containsKey('Authorization'), isFalse);
        return http.Response(jsonEncode({'data': {'ok': true}}), 200);
      }
      return http.Response('not found', 404);
    });

    final service = LeagueService(
      client: mockClient,
      baseUrl: 'https://worker.example.test',
      tokenProvider: ({bool forceRefresh = false}) async {
        tokenCalls++;
        return forceRefresh ? 'fresh' : (tokenCalls == 1 ? 'stale' : 'fresh');
      },
    );

    expect(await service.username(), 'Atlas_01');
    expect(requests.length, 2);
    expect(requests[0].headers['Authorization'], 'Bearer stale');
    expect(requests[1].headers['Authorization'], 'Bearer fresh');

    final board = await service.board(BoardPeriod.day);
    expect(board.mine?.rank, 12);

    await expectLater(
      service.status(),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'resource-exhausted')),
    );

    await service.deleteAccount();

    final guestService = LeagueService(
      client: mockClient,
      baseUrl: 'https://worker.example.test',
      tokenProvider: ({bool forceRefresh = false}) async => null,
    );
    await guestService.submitFeedback(category: 'bug', message: 'Test hata mesajı');
  });

  test('GlobalAudioController manages sleep timer lifecycle cleanly', () {
    final ctrl = GlobalAudioController();
    addTearDown(ctrl.dispose);

    expect(ctrl.sleepRemaining, isNull);
    ctrl.setSleepTimer(const Duration(minutes: 15));
    expect(ctrl.sleepRemaining, const Duration(minutes: 15));
    ctrl.setSleepTimer(null);
    expect(ctrl.sleepRemaining, isNull);
  });

  testWidgets('AccountGate shows legal links in preview mode', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(),
        home: const AccountGate(configured: false),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Gizlilik Politikası'));
    expect(find.text('Gizlilik Politikası'), findsOneWidget);
    expect(find.text('Kullanım Koşulları'), findsOneWidget);
  });

  testWidgets('AccountGate shows guest option when configured', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(),
        home: AccountGate(
          configured: true,
          authStream: const Stream.empty(),
          initialUser: null,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Google ile devam et'));
    expect(find.text('Google ile devam et'), findsOneWidget);
    expect(find.text('Giriş yapmadan keşfet'), findsOneWidget);
    await t.ensureVisible(find.text('Gizlilik Politikası'));
    expect(find.text('Gizlilik Politikası'), findsOneWidget);
    expect(find.text('Kullanım Koşulları'), findsOneWidget);
  });

  testWidgets('WorldMapPicker displays OSM/CARTO attribution and disposes cleanly', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(),
        home: Scaffold(
          body: WorldMapPicker(
            revealed: false,
            enabled: true,
            onSubmitGuess: (_, __) {},
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    expect(find.textContaining('CARTO'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  testWidgets('FrequencyVisualizer stops repeating animation when idle or paused', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(),
        home: const Scaffold(
          body: FrequencyVisualizer(
            isPlaying: false,
            isTuning: false,
            volume: 0.8,
            dialProgress: 0.5,
          ),
        ),
      ),
    );
    // If AnimationController were repeating forever, pumpAndSettle would time out!
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text('DURAKLATILDI'), findsOneWidget);
  });

  testWidgets('FeedbackSheet validates message length', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(),
        home: const Scaffold(body: FeedbackSheet()),
      ),
    );
    await t.tap(find.text('Gönder'));
    await t.pumpAndSettle();
    expect(find.text('Lütfen en az 5 karakter yaz.'), findsOneWidget);
  });
}
