import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/models/notification_preferences.dart';
import 'package:calm_campus/services/notification_service.dart';
import 'package:calm_campus/widgets/notification_preferences_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('formatAppointmentMessage keeps previews discreet when discreetMode is enabled', () {
    const discreetPrefs = NotificationPreferences(discreetMode: true);
    final confirmed = NotificationService.formatAppointmentMessage(
      event: 'confirmed',
      preferences: discreetPrefs,
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
    );
    expect(confirmed.title, 'CalmCampus');
    expect(confirmed.body, isNot(contains('Fri, Jan 2')));
    expect(confirmed.body, isNot(contains('counselling')));

    final cancelled = NotificationService.formatAppointmentMessage(
      event: 'cancelled',
      preferences: discreetPrefs,
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
    );
    expect(cancelled.title, 'CalmCampus');
    expect(cancelled.body, isNot(contains('10:00 AM')));

    const detailedPrefs = NotificationPreferences(discreetMode: false);
    final detailedReminder = NotificationService.formatAppointmentMessage(
      event: 'reminder',
      preferences: detailedPrefs,
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
    );
    expect(detailedReminder.title, 'Upcoming appointment reminder');
    expect(detailedReminder.body, contains('Fri, Jan 2 at 10:00 AM'));
  });

  test('NotificationService respects disabled notification preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final service = NotificationService.instance;
    await service.savePreferences(
      const NotificationPreferences(
        confirmationsEnabled: false,
        cancellationsEnabled: true,
        remindersEnabled: false,
        discreetMode: true,
      ),
    );

    expect(
      await service.notifyAppointmentConfirmed(dateLabel: 'Fri, Jan 2', slotLabel: '10:00 AM'),
      isNull,
    );
    expect(
      await service.notifyAppointmentReminder(dateLabel: 'Fri, Jan 2', slotLabel: '10:00 AM'),
      isNull,
    );
    final cancelled = await service.notifyAppointmentCancelled(
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
    );
    expect(cancelled, isNotNull);
    expect(cancelled!.title, 'CalmCampus');
  });

  testWidgets('NotificationPreferencesSheet toggles discreet mode and persists preferences', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NotificationPreferencesSheet(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Discreet previews'), findsOneWidget);
    expect(find.text('Friendly reminder: you have an upcoming check-in.'), findsOneWidget);

    await tester.tap(find.text('Discreet previews'));
    await tester.pumpAndSettle();

    expect(find.text('Upcoming appointment reminder'), findsOneWidget);
    expect(find.textContaining('Fri, Jan 2 at 10:00 AM'), findsOneWidget);

    final loaded = await NotificationService.instance.loadPreferences();
    expect(loaded.discreetMode, isFalse);
  });
}
