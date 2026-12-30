import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../core/app_brand.dart';

typedef Json = Map<String, dynamic>;

Json _map(Object? value) => Map<String, dynamic>.from(value as Map);

class ApiException implements Exception {
  final String code;
  final String message;

  const ApiException(this.code, this.message);

  @override
  String toString() => 'ApiException($code): $message';
}

String _normalizeErrorCode(String? raw) {
  if (raw == null || raw.isEmpty) return 'unavailable';
  return raw.trim().toLowerCase().replaceAll('_', '-');
}

String studioError(Object error, {bool isEn = false}) {
  String t(String tr, String en) => isEn ? en : tr;
  if (error is ApiException) {
    return switch (error.code) {
      'already-exists' => t(
        'Bu kullanıcı adı alınmış. Başka bir ad dene.',
        'That username is already taken. Try another one.',
      ),
      'unauthenticated' || 'user-token-expired' => t(
        'Oturum süren doldu. Google hesabınla yeniden giriş yap.',
        'Your session expired. Sign in again with Google.',
      ),
      'failed-precondition' =>
        error.message.isNotEmpty
            ? error.message
            : t('Seri değişti. Sayfayı yenile.', 'Daily series updated. Refresh the page.'),
      'invalid-argument' =>
        error.message.isNotEmpty
            ? error.message
            : t('Girilen bilgi geçersiz.', 'The entered value is invalid.'),
      'resource-exhausted' => t(
        'Çok fazla istek gönderildi. Lütfen biraz bekleyip tekrar dene.',
        'Too many requests. Please wait a moment and try again.',
      ),
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' => t(
        'Sunucuya ulaşılamadı. İnternet bağlantını kontrol edip tekrar dene.',
        'Could not reach the server. Check your connection and try again.',
      ),
      'not-found' => t(
        'Yarışma servisine ulaşılamadı. Biraz sonra tekrar dene.',
        'Challenge service could not be reached. Try again shortly.',
      ),
      'not-configured' => t(
        'Sunucu adresi yapılandırılmamış. Bu sürümde çevrimdışı modlar açık.',
        'Server URL is not configured. Offline modes are available in this build.',
      ),
      _ => error.message.isNotEmpty
          ? error.message
          : t(
              'İşlem tamamlanamadı (${error.code}). Tekrar deneyebilirsin.',
              'Request failed (${error.code}). You can try again.',
            ),
    };
  }
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'requires-recent-login' => t(
        'Güvenlik için hesabını silmeden önce Google ile yeniden giriş yap.',
        'For security, sign in again with Google before deleting your account.',
      ),
      'user-token-expired' || 'unauthenticated' => t(
        'Oturum süren doldu. Google hesabınla yeniden giriş yap.',
        'Your session expired. Sign in again with Google.',
      ),
      'network-request-failed' => t(
        'İnternet bağlantını kontrol edip tekrar dene.',
        'Check your internet connection and try again.',
      ),
      _ => t(
        'Kimlik doğrulama işlemi tamamlanamadı (${error.code}).',
        'Authentication could not be completed (${error.code}).',
      ),
    };
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'already-exists' => t(
        'Bu kullanıcı adı alınmış. Başka bir ad dene.',
        'That username is already taken. Try another one.',
      ),
      'unauthenticated' || 'user-token-expired' => t(
        'Oturum süren doldu. Google hesabınla yeniden giriş yap.',
        'Your session expired. Sign in again with Google.',
      ),
      'failed-precondition' =>
        error.message ??
            t('Seri değişti. Sayfayı yenile.', 'Daily series updated. Refresh the page.'),
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' => t(
        'Sunucuya ulaşılamadı. İnternet bağlantını kontrol edip tekrar dene.',
        'Could not reach the server. Check your connection and try again.',
      ),
      'not-found' => t(
        'Yarışma servisine ulaşılamadı. Biraz sonra tekrar dene.',
        'Challenge service could not be reached. Try again shortly.',
      ),
      _ => t(
        'İşlem tamamlanamadı (${error.code}). Tekrar deneyebilirsin.',
        'Request failed (${error.code}). You can try again.',
      ),
    };
  }
  return t(
    'Veri alınamadı. Bağlantını kontrol edip tekrar dene.',
    'Could not load data. Check your connection and try again.',
  );
}

class RevealedStation {
  final String url;
  final String name;
  final String language;
  final String state;
  final List<String> tags;

  RevealedStation(Json j)
    : url = (j['url'] as String? ?? '').trim(),
      name = (j['name'] as String? ?? '').trim(),
      language = (j['language'] as String? ?? '').trim(),
      state = (j['state'] as String? ?? '').trim(),
      tags = List<String>.from(j['tags'] ?? const []);
}

class DailyAnswer {
  final String country, choice;
  final int points;
  final bool correct;
  DailyAnswer(Json j)
    : country = j['country'],
      choice = j['choice'],
      points = (j['points'] as num).toInt(),
      correct = j['correct'] == true;
}

class DailyRun {
  final String day, stage;
  final int index, total, correct, streak, untilRolloverMs;
  final List<DailyAnswer> history;
  final List<String> choices, urls;
  final List<RevealedStation> revealStations;

  DailyRun(Json j)
    : day = j['day'],
      stage = j['stage'],
      index = (j['index'] as num).toInt(),
      total = (j['total'] as num).toInt(),
      correct = (j['correct'] as num).toInt(),
      streak = (j['streak'] as num).toInt(),
      untilRolloverMs = (j['untilRolloverMs'] as num?)?.toInt() ?? 86400000,
      history = (j['history'] as List)
          .map((a) => DailyAnswer(_map(a)))
          .toList(),
      choices = List<String>.from(j['clip']?['choices'] ?? const []),
      urls = List<String>.from(j['clip']?['urls'] ?? const []),
      revealStations = ((j['revealStations'] as List?) ?? const [])
          .whereType<Map>()
          .map((s) => RevealedStation(Map<String, dynamic>.from(s)))
          .toList();

  bool get done => stage == 'done';
}

enum BoardPeriod {
  day('Günlük'),
  week('Haftalık'),
  month('Aylık');

  final String label;
  const BoardPeriod(this.label);
}

class BoardRow {
  final String name;
  final int points, correct, plays;
  final bool me;
  final String? id;
  final int? rank;

  BoardRow(Json j)
    : name = j['name'],
      points = (j['points'] as num).toInt(),
      correct = (j['correct'] as num).toInt(),
      plays = (j['plays'] as num).toInt(),
      me = j['me'] == true,
      id = j['id'] as String?,
      rank = (j['rank'] as num?)?.toInt();
}

class BoardPage {
  final String periodKey;
  final List<BoardRow> rows;
  final BoardRow? mine;
  final Json? after;

  BoardPage(Json j)
    : periodKey = j['periodKey'],
      rows = (j['rows'] as List).map((v) => BoardRow(_map(v))).toList(),
      mine = j['mine'] == null ? null : BoardRow(_map(j['mine'])),
      after = j['after'] == null ? null : _map(j['after']);
}

typedef TokenProvider = Future<String?> Function({bool forceRefresh});

class LeagueService {
  final http.Client _client;
  final TokenProvider _tokenProvider;
  final String _baseUrl;

  LeagueService({
    http.Client? client,
    TokenProvider? tokenProvider,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _tokenProvider = tokenProvider ?? _defaultTokenProvider,
       _baseUrl = (baseUrl ?? AppBrand.workerUrl).trim();

  static Future<String?> _defaultTokenProvider({bool forceRefresh = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return user.getIdToken(forceRefresh);
  }

  Future<Json> _call(
    String name,
    Json input, {
    bool requireAuth = true,
  }) async {
    if (_baseUrl.isEmpty) {
      throw const ApiException(
        'not-configured',
        'Sunucu adresi yapılandırılmamış.',
      );
    }

    final uri = Uri.parse(_baseUrl).resolve('/$name');
    final token = await _tokenProvider(forceRefresh: false);
    if (requireAuth && (token == null || token.isEmpty)) {
      throw const ApiException(
        'unauthenticated',
        'Google hesabınla yeniden giriş yap.',
      );
    }

    var response = await _sendPost(uri, input, token);
    if (response.statusCode == 401 && requireAuth) {
      final refreshed = await _tokenProvider(forceRefresh: true);
      if (refreshed != null && refreshed.isNotEmpty) {
        response = await _sendPost(uri, input, refreshed);
      }
    }

    Json? body;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        body = Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body == null) {
        throw const ApiException('unavailable', 'Geçersiz sunucu yanıtı.');
      }
      final data = body['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return body;
    }

    final err = body?['error'];
    final code = err is Map
        ? _normalizeErrorCode(err['status'] as String?)
        : switch (response.statusCode) {
            401 => 'unauthenticated',
            404 => 'not-found',
            409 => 'already-exists',
            429 => 'resource-exhausted',
            400 => 'invalid-argument',
            _ => 'unavailable',
          };
    final message = err is Map ? (err['message'] as String? ?? '') : '';
    throw ApiException(code, message);
  }

  Future<http.Response> _sendPost(Uri uri, Json input, String? token) async {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    try {
      return await _client
          .post(uri, headers: headers, body: jsonEncode({'data': input}))
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw const ApiException(
        'deadline-exceeded',
        'Sunucuya ulaşılamadı. Bağlantını kontrol edip tekrar dene.',
      );
    } on http.ClientException {
      throw const ApiException(
        'network-request-failed',
        'Sunucuya ulaşılamadı. Bağlantını kontrol edip tekrar dene.',
      );
    }
  }

  Future<String?> username() async =>
      (await _call('radioProfile', {'action': 'get'}))['name'] as String?;

  Future<String> saveUsername(String name) async =>
      (await _call('radioProfile', {'action': 'set', 'name': name}))['name']
          as String;

  Future<DailyRun> status() async =>
      DailyRun(await _call('radioDaily', {'action': 'status'}));

  Future<DailyRun> open(DailyRun run) async => DailyRun(
    await _call('radioDaily', {
      'action': 'open',
      'day': run.day,
      'index': run.index,
    }),
  );

  Future<DailyRun> answer(DailyRun run, String choice) async => DailyRun(
    await _call('radioDaily', {
      'action': 'answer',
      'day': run.day,
      'index': run.index,
      'choice': choice,
    }),
  );

  Future<DailyRun> skip(DailyRun run) async => DailyRun(
    await _call('radioDaily', {
      'action': 'skip',
      'day': run.day,
      'index': run.index,
    }),
  );

  Future<BoardPage> board(
    BoardPeriod period, {
    Json? after,
    String? periodKey,
  }) async => BoardPage(
    await _call('radioBoard', {
      'period': period.name,
      'after': after,
      'periodKey': periodKey,
    }),
  );

  Future<void> deleteAccount() async {
    await _call('radioAccount', {'action': 'delete'});
  }

  Future<void> submitFeedback({
    required String category,
    required String message,
    String appVersion = '',
    String deviceInfo = '',
  }) async {
    await _call(
      'radioFeedback',
      {
        'category': category,
        'message': message,
        'appVersion': appVersion,
        'deviceInfo': deviceInfo,
      },
      requireAuth: false,
    );
  }

  Future<List<Json>> listFavorites() async {
    final data = await _call('radioFavorites', {'action': 'list'});
    final items = data['items'];
    if (items is! List) return const [];
    return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> addFavorite(Json station) async {
    await _call('radioFavorites', {'action': 'add', ...station});
  }

  Future<void> removeFavorite(String stationUuid) async {
    await _call('radioFavorites', {
      'action': 'remove',
      'stationUuid': stationUuid,
    });
  }

  Future<List<Json>> listPassportStamps() async {
    final data = await _call('radioPassport', {'action': 'list'});
    final items = data['items'];
    if (items is! List) return const [];
    return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> upsertPassportStamps(List<Json> stamps) async {
    if (stamps.isEmpty) return;
    await _call('radioPassport', {
      'action': 'upsert',
      'stamps': stamps,
    });
  }

  Future<List<Json>> listSavedTracks() async {
    final data = await _call('radioTracks', {'action': 'list'});
    final items = data['items'];
    if (items is! List) return const [];
    return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> addSavedTrack(Json track) async {
    await _call('radioTracks', {'action': 'add', ...track});
  }

  Future<void> removeSavedTrack(String trackId) async {
    await _call('radioTracks', {
      'action': 'remove',
      'trackId': trackId,
    });
  }
}
