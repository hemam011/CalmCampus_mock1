import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('App shell renders CalmCampus navigation', (tester) async {
    await tester.pumpWidget(const CalmCampusApp());
    await tester.pumpAndSettle();

    expect(find.text('CalmCampus'), findsOneWidget);
    expect(find.text('Check-in'), findsWidgets);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Resources'), findsOneWidget);
  });
}
