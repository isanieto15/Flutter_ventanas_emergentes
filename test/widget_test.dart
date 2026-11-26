import 'package:background_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('registers water and updates daily progress', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Aqua'), findsOneWidget);
    expect(find.text('0 ml'), findsOneWidget);

    await tester.ensureVisible(find.text('+250 ml'));
    await tester.tap(find.text('+250 ml'));
    await tester.pump();

    expect(find.text('250 ml'), findsOneWidget);
    expect(find.text('Llevas 13% de tu meta diaria'), findsOneWidget);
  });
}
