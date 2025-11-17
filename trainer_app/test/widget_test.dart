import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_app/main.dart';

void main() {
  testWidgets('App builds and shows Home', (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });
}
