import 'package:flutter_test/flutter_test.dart';
import 'package:radyo_avcisi/main.dart';

void main() {
  testWidgets('Ana ekran marka ve modlarla hatasız açılmalı', (WidgetTester tester) async {
    await tester.pumpWidget(const RadyoAvcisiApp());
    expect(find.text('RADYO AVCISI'), findsOneWidget);
    expect(find.text('Oyun Modları'), findsOneWidget);
    expect(find.text('Klasik Mod'), findsOneWidget);
    expect(find.text('Harita Modu'), findsOneWidget);
  });
}
