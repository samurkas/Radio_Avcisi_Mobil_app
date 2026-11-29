import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radyo_avcisi/screens/board_page.dart';
import 'package:radyo_avcisi/screens/daily_page.dart';
import 'package:radyo_avcisi/services/league_service.dart';
import 'package:radyo_avcisi/theme/app_theme.dart';

class _League extends LeagueService {
  @override
  Future<DailyRun> status() async => DailyRun({
    'day': '2026-11-29',
    'stage': 'done',
    'index': 5,
    'total': 3500,
    'correct': 4,
    'streak': 3,
    'history': List.generate(
      5,
      (i) => {
        'country': 'FR',
        'choice': i == 4 ? 'DE' : 'FR',
        'correct': i != 4,
        'points': i == 4 ? 0 : 875,
      },
    ),
  });
  @override
  Future<BoardPage> board(
    BoardPeriod period, {
    Json? after,
    String? periodKey,
  }) async {
    final score = period == BoardPeriod.day ? 3500 : 6500;
    final row = {
      'id': 'p1',
      'name': 'Avcı Test',
      'points': score,
      'correct': 4,
      'plays': 1,
      'me': true,
    };
    return BoardPage({
      'periodKey': period == BoardPeriod.day ? 'd-2026-11-29' : 'w-2026-11-23',
      'rows': after == null
          ? [row]
          : [
              {...row, 'id': 'p2', 'name': 'Avcı İki', 'me': false},
            ],
      'after': after == null ? {'id': 'p1', 'points': score} : null,
      'mine': row,
    });
  }
}

void main() {
  Widget app(Widget child) => MaterialApp(
    theme: AppTheme.buildDarkTheme(),
    home: Scaffold(body: child),
  );
  testWidgets('Tamamlanan seriden yalnızca sıralamaya geçilir', (t) async {
    bool opened = false;
    await t.pumpWidget(
      app(
        DailyPage(
          preview: false,
          league: _League(),
          onBoard: () => opened = true,
          onPractice: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Bugünkü av tamamlandı'), findsOneWidget);
    await t.ensureVisible(find.text('Sıralamayı gör'));
    await t.tap(find.text('Sıralamayı gör'));
    expect(opened, isTrue);
    expect(find.text('Günlük seriyi başlat'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Sıralama dönemi ve sonraki sayfa gerçek durumdan okunur', (
    t,
  ) async {
    await t.pumpWidget(app(BoardScreen(preview: false, league: _League())));
    await t.pumpAndSettle();
    expect(find.text('3500 puan'), findsOneWidget);
    await t.tap(find.text('Haftalık'));
    await t.pumpAndSettle();
    expect(find.text('6500 puan'), findsOneWidget);
    await t.ensureVisible(find.text('Daha fazla oyuncu'));
    await t.tap(find.text('Daha fazla oyuncu'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Avcı İki'));
    expect(find.text('Avcı İki'), findsOneWidget);
  });
}
