import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

typedef Json = Map<String, dynamic>;

Json _map(Object? value) => Map<String, dynamic>.from(value as Map);

String studioError(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'already-exists' => 'Bu kullanıcı adı alınmış. Başka bir ad dene.',
      'unauthenticated' || 'user-token-expired' =>
        'Oturum süren doldu. Google hesabınla yeniden giriş yap.',
      'failed-precondition' => error.message ?? 'Seri değişti. Sayfayı yenile.',
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' =>
        'Sunucuya ulaşılamadı. İnternet bağlantını kontrol edip tekrar dene.',
      'not-found' => 'Yarışma servisine ulaşılamadı. Biraz sonra tekrar dene.',
      _ => 'İşlem tamamlanamadı (${error.code}). Tekrar deneyebilirsin.',
    };
  }
  return 'Veri alınamadı. Bağlantını kontrol edip tekrar dene.';
}

class DailyAnswer {
  final String country, choice;
  final int points;
  final bool correct;
  DailyAnswer(Json j)
    : country = j['country'],
      choice = j['choice'],
      points = j['points'],
      correct = j['correct'];
}

class DailyRun {
  final String day, stage;
  final int index, total, correct, streak, untilRolloverMs;
  final List<DailyAnswer> history;
  final List<String> choices, urls;
  DailyRun(Json j)
    : day = j['day'],
      stage = j['stage'],
      index = j['index'],
      total = j['total'],
      correct = j['correct'],
      streak = j['streak'],
      untilRolloverMs = j['untilRolloverMs'] ?? 86400000,
      history = (j['history'] as List)
          .map((a) => DailyAnswer(_map(a)))
          .toList(),
      choices = List<String>.from(j['clip']?['choices'] ?? const []),
      urls = List<String>.from(j['clip']?['urls'] ?? const []);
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
  BoardRow(Json j)
    : name = j['name'],
      points = j['points'],
      correct = j['correct'],
      plays = j['plays'],
      me = j['me'] == true,
      id = j['id'];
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

class LeagueService {
  Future<Json> _call(String name, Json input) async {
    const endpoint = String.fromEnvironment('RADIO_WORKER_URL');
    final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
    final callable = endpoint.isEmpty
        ? functions.httpsCallable(name)
        : functions.httpsCallableFromUri(Uri.parse(endpoint).resolve('/$name'));
    final result = await callable.call<dynamic>(input);
    return _map(result.data);
  }

  Future<String?> username() async =>
      (await _call('radioProfile', {'action': 'get'}))['name'] as String?;

  Future<String> saveUsername(String name) async =>
      (await _call('radioProfile', {'action': 'set', 'name': name}))['name'] as String;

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
}
