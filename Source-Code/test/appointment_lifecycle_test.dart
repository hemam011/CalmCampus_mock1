import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/providers/app_state.dart';
import 'package:calm_campus/screens/dashboard_screen.dart';
import 'package:calm_campus/services/student_dashboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('StudentDashboardService supports booking, rescheduling, and cancelling appointments', () async {
    SharedPreferences.setMockInitialValues({});
    final service = StudentDashboardService();

    final booked = await service.bookAppointment(
      topic: 'Anxiety',
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
      mode: 'Online',
      counsellorId: 'counsellor-maya',
      counsellorName: 'Dr. Maya Nair',
    );
    expect(booked.status, 'pending');
    expect(booked.statusLabel, 'Pending');

    await service.rescheduleAppointment(
      id: booked.id,
      dateLabel: 'Sat, Jan 3',
      slotLabel: '2:30 PM',
      mode: 'Offline',
    );
    final afterReschedule = await service.loadAppointments();
    expect(afterReschedule.first.status, 'rescheduled');
    expect(afterReschedule.first.statusLabel, 'Rescheduled');
    expect(afterReschedule.first.dateLabel, 'Sat, Jan 3');
    expect(afterReschedule.first.slotLabel, '2:30 PM');
    expect(afterReschedule.first.mode, 'Offline');
    expect(afterReschedule.first.isUpcoming, isTrue);

    await service.cancelAppointment(booked.id);
    final afterCancel = await service.loadAppointments();
    expect(afterCancel.first.status, 'cancelled');
    expect(afterCancel.first.statusLabel, 'Cancelled');
    expect(afterCancel.first.isUpcoming, isFalse);
  });

  testWidgets('DashboardScreen supports viewing, rescheduling, and cancelling appointments', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = AppState();
    await appState.load();
    final dashboardService = StudentDashboardService();
    await dashboardService.bookAppointment(
      topic: 'Academic stress',
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
      mode: 'Online',
      counsellorId: 'counsellor-maya',
      counsellorName: 'Dr. Maya Nair',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          notifier: appState,
          child: DashboardScreen(
            onCheckIn: () {},
            dashboardService: dashboardService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Pending'), 250, scrollable: find.byType(Scrollable).first);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Reschedule'), findsOneWidget);

    // Reschedule the appointment to Offline.
    await tester.ensureVisible(find.text('Reschedule'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reschedule'));
    await tester.pumpAndSettle();
    final offlineChoice = find.widgetWithText(ChoiceChip, 'Offline');
    await tester.ensureVisible(offlineChoice);
    await tester.pumpAndSettle();
    await tester.tap(offlineChoice);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();

    expect(find.text('Rescheduled'), findsOneWidget);
    expect(find.textContaining('Offline'), findsWidgets);

    // Cancel the appointment.
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Reschedule'), findsNothing);
  });
}
