import 'package:flutter_test/flutter_test.dart';
import 'package:radyo_avcisi/main.dart';

void main() {
  testWidgets('Ana ekran hatasız açılmalı', (WidgetTester tester) async {
    await tester.pumpWidget(const RadyoAvcisiApp());
    expect(find.text('RADYO AVCISI'), findsOneWidget);
    expect(find.text('Oyun Modları'), findsOneWidget);
  });
}
