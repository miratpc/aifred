import 'package:flutter_test/flutter_test.dart';

import 'package:aifred/main.dart';

void main() {
  testWidgets('starts on the welcome page', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Welcome to AIfred Coach'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
