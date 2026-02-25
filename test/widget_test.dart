import 'package:flutter_test/flutter_test.dart';
import 'package:terminus/main.dart';

void main() {
  testWidgets('App loads home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const TerminusApp());
    expect(find.text('Terminus'), findsOneWidget);
  });
}
