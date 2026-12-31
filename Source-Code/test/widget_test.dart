import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> bootToOnboarding(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CalmCampusApp());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  }

  testWidgets('App starts at splash and shows separate onboarding entry points', (tester) async {
    await bootToOnboarding(tester);

    expect(find.text('Welcome to CalmCampus'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Student registration'), findsOneWidget);
    expect(find.text('Counsellor login'), findsOneWidget);
    expect(find.text('Counsellor registration (approval required)'), findsOneWidget);
    expect(find.text('Administrator login'), findsOneWidget);
    expect(find.text('Continue anonymously'), findsOneWidget);
  });

  testWidgets('Counsellor registration opens pending approval screen in demo mode', (tester) async {
    await bootToOnboarding(tester);

    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Counsellor login').first);
    await tester.pumpAndSettle();
    expect(find.text('New counsellor? Request access'), findsOneWidget);

    await tester.tap(find.text('New counsellor? Request access'));
    await tester.pumpAndSettle();
    expect(find.text('Counsellor registration'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Doe');
    await tester.enterText(find.byType(TextFormField).at(1), 'alex@campus.edu');
    await tester.enterText(find.byType(TextFormField).at(2), 'Calm2026');
    await tester.enterText(find.byType(TextFormField).at(3), 'Calm2026');
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Approval pending'), findsOneWidget);
  });

  testWidgets('Anonymous mode issues pseudonymous ID and supports check-ins, resources and requests', (tester) async {
    await bootToOnboarding(tester);

    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue anonymously'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Pseudonymous ID: CC-'), findsOneWidget);
    expect(find.text('How are you feeling right now?'), findsOneWidget);

    // Save an anonymous mood check-in.
    await tester.scrollUntilVisible(
      find.text('Save check-in'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save check-in'));
    await tester.pumpAndSettle();
    expect(find.text('Check-in saved. Take it one step at a time.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // View anonymous history.
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Your reflections, in one place.'), findsWidgets);
    expect(find.text('Okay'), findsWidgets);

    // View anonymous resources.
    await tester.tap(find.text('Resources'));
    await tester.pumpAndSettle();
    expect(find.text('Private by design'), findsOneWidget);
    expect(find.text('Quick breathing'), findsOneWidget);

    // Submit a counselling request with the pseudonymous ID.
    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    expect(find.text('Request a counselling check-in'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField),
      'I have been feeling stressed about exams and could use support.',
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send counselling request'));
    await tester.pumpAndSettle();

    expect(find.text('Pending review'), findsOneWidget);
    expect(find.textContaining('I have been feeling stressed about exams'), findsOneWidget);
  });
}
