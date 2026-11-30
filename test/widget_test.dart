import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:radyo_avcisi/main.dart';

void main() {
  testWidgets('Önizleme, dört alt menü, oyunlar, dil seçimi ve sıralama', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const RadyoAvcisiApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Uygulamayı keşfet'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Uygulamayı keşfet'));
    await tester.pumpAndSettle();
    expect(find.text('Günlük Av'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    final accountAction = find.text('Hesap durumunu gör');
    await tester.ensureVisible(accountAction);
    await tester.tap(accountAction);
    await tester.pumpAndSettle();
    expect(find.text('Cihaz önizlemesi'), findsOneWidget);
    Navigator.of(tester.element(find.text('Cihaz önizlemesi'))).pop();
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(accountAction, findsOneWidget);
    await tester.tap(find.text('Rastgele').last);
    await tester.pumpAndSettle();
    expect(find.text('Rastgele oyuna başla'), findsOneWidget);
    await tester.tap(find.text('Dil Atölyesi').last);
    await tester.pumpAndSettle();
    expect(find.text('İngilizce'), findsOneWidget);
    await tester.tap(find.text('Sıralama').last);
    await tester.pumpAndSettle();
    expect(find.text('Haftalık'), findsOneWidget);
    await tester.tap(find.text('Aylık'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
