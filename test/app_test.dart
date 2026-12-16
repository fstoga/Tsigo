import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/app/app.dart';

void main() {
  testWidgets('TsigoApp shows the habits screen on startup', (tester) async {
    await tester.pumpWidget(const TsigoApp());

    expect(find.text('Tsigo'), findsOneWidget);
    expect(find.text('Todavía no hay hábitos'), findsOneWidget);
  });
}
