import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/screens/counsellor_screen.dart';
import 'package:calm_campus/services/student_dashboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CounsellorScreen manages appointments statuses and schedule slots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final dashboardService = StudentDashboardService();
    await dashboardService.bookAppointment(
      topic: 'Anxiety',
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
      mode: 'Online',
      counsellorId: 'counsellor-maya',
      counsellorName: 'Dr. Maya Nair',
      notes: 'Exam preparation stress',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CounsellorScreen(
          onSwitchRole: () async {},
          dashboardService: dashboardService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Starts on Requests tab with overview metrics.
    expect(find.text('Approved counsellor dashboard'), findsWidgets);
    expect(find.text('Anonymous counselling requests'), findsOneWidget);

    // Switch to Appointments tab and confirm the pending booking.
    await tester.tap(find.text('Appointments'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Anxiety · Dr. Maya Nair'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Anxiety · Dr. Maya Nair'), findsOneWidget);
    expect(find.text('Exam preparation stress'), findsOneWidget);

    await tester.ensureVisible(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed'), findsWidgets);

    // Filter by Confirmed.
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Confirmed'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Confirmed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Anxiety · Dr. Maya Nair'), findsOneWidget);

    // Complete the appointment.
    await tester.ensureVisible(find.text('Complete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final updated = await dashboardService.loadAppointments();
    expect(updated.first.status, 'completed');

    // Switch to Schedule tab and add a new time slot.
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add slot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add slot'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5:30 PM');
    await tester.tap(find.text('Add slot').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('5:30 PM'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('5:30 PM'), findsOneWidget);
  });
}
