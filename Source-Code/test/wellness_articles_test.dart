import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calm_campus/models/wellness_article.dart';
import 'package:calm_campus/screens/admin_screen.dart';
import 'package:calm_campus/screens/guide_screen.dart';
import 'package:calm_campus/services/wellness_article_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('WellnessArticle serializes and matches search queries', () {
    final article = WellnessArticle(
      id: 'a1',
      title: 'Calm breathing for exam anxiety',
      category: 'Anxiety',
      summary: 'A quick reset before tests.',
      content: 'Inhale slowly and focus on your breath.',
      readTime: '2 min read',
      updatedAt: DateTime(2026, 12, 31),
    );

    final restored = WellnessArticle.fromJson(article.toJson());
    expect(restored.title, article.title);
    expect(restored.category, 'Anxiety');
    expect(restored.matchesQuery('exam'), isTrue);
    expect(restored.matchesQuery('ANXIETY'), isTrue);
    expect(restored.matchesQuery('roommate'), isFalse);
  });

  test('WellnessArticleService loads defaults, saves, and deletes articles', () async {
    SharedPreferences.setMockInitialValues({});
    final service = WellnessArticleService();

    final initial = await service.loadArticles();
    expect(initial.map((a) => a.category).toSet(), containsAll(WellnessArticle.categories));

    final created = await service.saveArticle(
      WellnessArticle(
        id: '',
        title: 'Mindful journaling',
        category: 'Self-care',
        summary: 'Write for five minutes before sleep.',
        content: 'Journaling clears mental clutter.',
        readTime: '3 min read',
        updatedAt: DateTime(2026, 12, 31),
      ),
    );
    expect(created.id, isNotEmpty);

    final afterSave = await service.loadArticles();
    expect(afterSave.any((a) => a.id == created.id), isTrue);

    await service.deleteArticle(created.id);
    final afterDelete = await service.loadArticles();
    expect(afterDelete.any((a) => a.id == created.id), isFalse);
  });

  testWidgets('GuideScreen supports searching and category filtering of wellness articles', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(
        home: GuideScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Resetting after academic overload'), findsOneWidget);
    expect(find.text('Setting kind boundaries with roommates and friends'), findsOneWidget);

    // Filter by Anxiety category.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Anxiety'));
    await tester.pumpAndSettle();
    expect(find.text('Grounding when worry spirals'), findsOneWidget);
    expect(find.text('Resetting after academic overload'), findsNothing);

    // Reset to All and search by keyword.
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'boundaries');
    await tester.pumpAndSettle();
    expect(find.text('Setting kind boundaries with roommates and friends'), findsOneWidget);
    expect(find.text('Grounding when worry spirals'), findsNothing);
  });

  testWidgets('AdminScreen allows creating a new wellness article', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MaterialApp(
        home: AdminScreen(onSwitchRole: () async {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('New article'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('New article'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Managing finals week stress');
    await tester.enterText(find.byType(TextField).at(2), 'Short breaks protect focus.');
    await tester.enterText(find.byType(TextField).at(3), 'Step away for 5 minutes every hour.');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Managing finals week stress'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Managing finals week stress'), findsOneWidget);
  });
}
