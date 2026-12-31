import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/models/appointment.dart';
import 'package:calm_campus/models/counsellor_profile.dart';
import 'package:calm_campus/screens/counsellor_directory_screen.dart';
import 'package:calm_campus/services/counsellor_directory_service.dart';
import 'package:calm_campus/services/student_dashboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CounsellorProfile serializes qualifications, expertise, availability and booking options', () {
    const profile = CounsellorProfile(
      uid: 'c1',
      name: 'Dr. Maya Nair',
      qualifications: 'Ph.D. Counselling Psychology',
      expertise: ['Academic stress', 'Anxiety'],
      availability: ['Tomorrow · 10:00 AM'],
      bookingModes: ['In-person', 'Video'],
      status: 'active',
    );

    expect(profile.isApproved, isTrue);
    final restored = CounsellorProfile.fromJson(profile.toJson());
    expect(restored.qualifications, 'Ph.D. Counselling Psychology');
    expect(restored.expertise, containsAll(['Academic stress', 'Anxiety']));
    expect(restored.availability, contains('Tomorrow · 10:00 AM'));
    expect(restored.bookingModes, containsAll(['In-person', 'Video']));
  });

  testWidgets('CounsellorDirectoryScreen displays approved counsellors and supports booking', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final dashboardService = StudentDashboardService();
    var bookedCallbackCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: CounsellorDirectoryScreen(
          directoryService: CounsellorDirectoryService(),
          dashboardService: dashboardService,
          onBooked: () => bookedCallbackCalled = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dr. Maya Nair'), findsOneWidget);
    expect(find.textContaining('Ph.D. Counselling Psychology'), findsOneWidget);
    expect(find.textContaining('Availability: 10:00 AM'), findsOneWidget);
    expect(find.textContaining('Booking options: Online / Offline'), findsOneWidget);

    // Filter by Relationships expertise.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Relationships'));
    await tester.pumpAndSettle();
    expect(find.text('Liam Carter, LMFT'), findsOneWidget);
    expect(find.text('Dr. Maya Nair'), findsNothing);

    // Book a session with Liam Carter, LMFT.
    await tester.ensureVisible(find.text('Book session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book session'));
    await tester.pumpAndSettle();
    expect(find.text('Book with Liam Carter, LMFT'), findsOneWidget);

    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();

    expect(bookedCallbackCalled, isTrue);
    final appointments = await dashboardService.loadAppointments();
    expect(appointments, hasLength(1));
    expect(appointments.first.counsellorName, 'Liam Carter, LMFT');
    expect(appointments.first.dateLabel, isNotEmpty);
    expect(appointments.first.mode, 'Online');
  });

  test('availableSlotsFor filters out already-booked slots for the same counsellor and date', () {
    final service = StudentDashboardService();
    const counsellor = CounsellorProfile(
      uid: 'c1',
      name: 'Dr. Maya Nair',
      qualifications: 'Ph.D.',
      expertise: ['Anxiety'],
      availability: ['10:00 AM', '2:30 PM', '4:00 PM'],
      bookingModes: ['Online', 'Offline'],
    );
    final existing = [
      CampusAppointment(
        id: 'apt-1',
        topic: 'Anxiety',
        dateLabel: 'Fri, Jan 2',
        slotLabel: '10:00 AM',
        mode: 'Offline',
        counsellorId: 'c1',
        counsellorName: 'Dr. Maya Nair',
        createdAt: DateTime(2026, 12, 31),
      ),
    ];

    final openOnFri = service.availableSlotsFor(
      counsellor: counsellor,
      dateLabel: 'Fri, Jan 2',
      existingAppointments: existing,
    );
    expect(openOnFri, ['2:30 PM', '4:00 PM']);

    final openOnSat = service.availableSlotsFor(
      counsellor: counsellor,
      dateLabel: 'Sat, Jan 3',
      existingAppointments: existing,
    );
    expect(openOnSat, ['10:00 AM', '2:30 PM', '4:00 PM']);
  });
}
