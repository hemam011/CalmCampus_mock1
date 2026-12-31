import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/providers/theme_controller.dart';
import 'package:calm_campus/screens/profile_settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ThemeController persists selected ThemeMode', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController();
    await controller.load();
    expect(controller.mode, ThemeMode.system);

    await controller.setMode(ThemeMode.dark);
    expect(controller.mode, ThemeMode.dark);

    final reloaded = ThemeController();
    await reloaded.load();
    expect(reloaded.mode, ThemeMode.dark);
  });

  testWidgets('ProfileSettingsScreen edits display name, toggles dark mode, and opens notification prefs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeController = ThemeController();
    await themeController.load();

    await tester.pumpWidget(
      ThemeControllerScope(
        notifier: themeController,
        child: AnimatedBuilder(
          animation: themeController,
          builder: (context, _) => MaterialApp(
            themeMode: themeController.mode,
            home: const ProfileSettingsScreen(roleLabel: 'Student'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Jordan Patel');
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile saved.'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(themeController.mode, ThemeMode.dark);

    await tester.ensureVisible(find.text('Notification preferences'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notification preferences'));
    await tester.pumpAndSettle();
    expect(find.text('Discreet previews'), findsOneWidget);
  });
}
