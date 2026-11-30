import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radyo_avcisi/screens/username_dialog.dart';
import 'package:radyo_avcisi/services/league_service.dart';

class _Names extends LeagueService {
  String name = 'Eski_78';
  @override
  Future<String?> username() async => name;
  @override
  Future<String> saveUsername(String value) async => name = value;
}

void main() {
  testWidgets('Mevcut adı gösterir, geçersiz adı engeller ve yeni adı kaydeder', (t) async {
    final service = _Names();
    await t.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => showDialog<bool>(
        context: context, builder: (_) => UsernameDialog(league: service),
      ), child: const Text('Profili aç')),
    ))));
    await t.tap(find.text('Profili aç'));
    await t.pumpAndSettle();
    expect(find.text('Eski_78'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'x');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(service.name,'Eski_78');
    expect(find.text('3–20 harf, rakam veya alt çizgi kullan.'),findsOneWidget);
    await t.enterText(find.byType(TextField),'İzmir_35');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(service.name,'İzmir_35');
    expect(find.byType(AlertDialog),findsNothing);
  });
}
