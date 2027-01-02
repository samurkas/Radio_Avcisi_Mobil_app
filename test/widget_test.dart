import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:radyo_avcisi/main.dart';

void main() {
  testWidgets(
    'Radyo Avcısı önizleme, dört ana sekme, Ayarlar tema geçişi ve Profil/Pasaport',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localeTestValue = const Locale('tr', 'TR');
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      SharedPreferences.setMockInitialValues({});
      PackageInfo.setMockInitialValues(
        appName: 'Radyo Avcısı',
        packageName: 'com.radyoavcisi.radyo_avcisi',
        version: '2.1.0',
        buildNumber: '7',
        buildSignature: '',
      );
      await tester.pumpWidget(const RadyoAvcisiApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Uygulamayı keşfet'),
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Uygulamayı keşfet'));
      await tester.pumpAndSettle();

      // Keşfet ana ekranı ve 4 sekme
      expect(find.text('Dünyayı canlı dinle'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(4));

      // Ayarlar tam sayfa & tema değiştirme
      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.text('Tema seçimi'), findsOneWidget);
      await tester.tap(find.text('Açık'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // Profil & Pasaport tam sayfa
      await tester.tap(find.byTooltip('Profil & Pasaport'));
      await tester.pumpAndSettle();
      expect(find.text('Dünya Ses Pasaportu'), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // Atlas sekmesi (harita attribution kontrolü)
      await tester.tap(find.text('Atlas').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('OpenStreetMap'), findsOneWidget);

      // Diller sekmesi
      await tester.tap(find.text('Diller').last);
      await tester.pumpAndSettle();
      expect(find.text('İngilizce'), findsOneWidget);

      // Yarışma birleşik sekmesi (Günlük / Pratik / Sıralama)
      await tester.tap(find.text('Yarışma').last);
      await tester.pumpAndSettle();
      expect(find.text('Günlük Av'), findsOneWidget);
      await tester.tap(find.text('Pratik'));
      await tester.pumpAndSettle();
      expect(find.text('Rastgele oyuna başla'), findsOneWidget);
      await tester.tap(find.text('Sıralama'));
      await tester.pumpAndSettle();
      expect(find.text('Haftalık'), findsOneWidget);
      await tester.tap(find.text('Aylık'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
}
