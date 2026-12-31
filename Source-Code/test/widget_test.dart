import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App starts at splash and routes to onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CalmCampusApp());
    expect(find.text('CalmCampus'), findsWidgets);

    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to CalmCampus'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Counsellor login'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Continue anonymously'), findsOneWidget);
  });
}
