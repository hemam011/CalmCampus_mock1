import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/providers/app_state.dart';
import 'package:calm_campus/screens/calculator_screen.dart';
import 'package:calm_campus/screens/history_screen.dart';
import 'package:calm_campus/services/student_mood_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Mood selection, optional notes, history display and entry deletion work end-to-end', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = AppState(repository: StudentMoodRepository());
    await appState.load();

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          notifier: appState,
          child: const CalculatorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select a mood and enter an optional note.
    await tester.tap(find.text('Great'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(TextField),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), 'Finished my morning study block');
    await tester.scrollUntilVisible(
      find.text('Save check-in'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save check-in'));
    await tester.pumpAndSettle();

    expect(find.text('Check-in saved. Take it one step at a time.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(appState.entries, hasLength(1));
    expect(appState.entries.first.mood, 'Great');
    expect(appState.entries.first.note, 'Finished my morning study block');

    // View history and delete the entry.
    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          notifier: appState,
          child: const HistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Great'), findsOneWidget);
    expect(find.text('Finished my morning study block'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete entry'));
    await tester.pumpAndSettle();

    expect(find.text('Check-in deleted.'), findsOneWidget);
    expect(find.text('No check-ins yet'), findsOneWidget);
    expect(appState.entries, isEmpty);

    // Reload from repository to verify deletion persisted.
    final reloadedState = AppState(repository: StudentMoodRepository());
    await reloadedState.load();
    expect(reloadedState.entries, isEmpty);
  });
}
