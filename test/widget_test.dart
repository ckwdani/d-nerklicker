import 'package:doenerklicker/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App startet mit Zähler bei 0', (tester) async {
    await tester.pumpWidget(const DoenerklickerApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Dürüm'), findsOneWidget);
    expect(find.text('Neu starten'), findsOneWidget);
  });
}
