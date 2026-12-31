import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/models/mood_entry.dart';
import 'package:calm_campus/providers/app_state.dart';
import 'package:calm_campus/screens/dashboard_screen.dart';
import 'package:calm_campus/services/student_dashboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('StudentDashboardService personalizes resources and CalmBot replies by mood', () {
    final service = StudentDashboardService();

    final stressedResources = service.recommendedResourcesForMood('Stressed');
    expect(stressedResources.first.category, 'Breathing');

    final greatResources = service.recommendedResourcesForMood('Great');
    expect(greatResources.first.category, 'Focus');

    final breathReply = service.calmBotReply('Help me breathe', latestMood: 'Low');
    expect(breathReply, contains('Low'));
    expect(breathReply, contains('Inhale'));

    final eventReply = service.calmBotReply('Suggest campus events', latestMood: 'Okay');
    expect(eventReply, contains('Peer Support Tea Circle'));
  });

  test('StudentDashboardService persists booked appointments and event RSVPs', () async {
    SharedPreferences.setMockInitialValues({});
    final service = StudentDashboardService();

    final apt = await service.bookAppointment(
      topic: 'Academic stress',
      slotLabel: 'Tomorrow · 10:00 AM',
      mode: 'Video',
    );
    expect(apt.isUpcoming, isTrue);

    final loaded = await service.loadAppointments();
    expect(loaded, hasLength(1));
    expect(loaded.first.mode, 'Video');

    await service.cancelAppointment(apt.id);
    final afterCancel = await service.loadAppointments();
    expect(afterCancel.first.isUpcoming, isFalse);

    final eventsAfterRsvp = await service.toggleEventRsvp('evt-mindful-walk');
    expect(eventsAfterRsvp.firstWhere((e) => e.id == 'evt-mindful-walk').isRsvped, isTrue);
  });

  testWidgets('Personalized DashboardScreen connects mood, CalmBot, appointments, resources and events', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = AppState();
    await appState.load();
    await appState.addEntry(
      MoodEntry(
        id: 'm1',
        mood: 'Stressed',
        note: 'Midterms coming up',
        createdAt: DateTime(2026, 12, 31, 10, 0),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          notifier: appState,
          child: DashboardScreen(onCheckIn: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Latest check-in: Stressed'), findsOneWidget);
    expect(find.text('CalmBot companion'), findsOneWidget);

    // Open CalmBot and send a quick prompt.
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('CalmBot'), findsOneWidget);
    await tester.tap(find.text('Help me breathe'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Inhale gently for 4 seconds'), findsOneWidget);
    await tester.tap(find.byTooltip('Close CalmBot'));
    await tester.pumpAndSettle();

    // Book an appointment.
    await tester.scrollUntilVisible(find.text('Book'), 250, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();
    expect(find.text('Academic stress'), findsOneWidget);

    // Verify mood-personalized resources section.
    await tester.scrollUntilVisible(find.text('For your Stressed mood'), 250, scrollable: find.byType(Scrollable).first);
    expect(find.text('For your Stressed mood'), findsOneWidget);

    // RSVP to a campus event.
    await tester.scrollUntilVisible(find.text('Mindful Campus Walk'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('RSVP').first);
    await tester.pumpAndSettle();
    expect(find.text('Going'), findsOneWidget);
  });
}
