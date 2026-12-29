import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/data/fixtures/fixture_ai.dart';
import 'package:nubcal/domain/models/calendar.dart';
import 'package:nubcal/domain/models/meal.dart';
import 'package:nubcal/ui/meals/views/meal_editor.dart';

import '../support/harness.dart';

void main() {
  testWidgets('set up, correct a sample meal, save and reopen Home', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await startApp(tester, repository, const FixtureAi());
    await tester.scrollUntilVisible(
      find.text('Save and continue'),
      100,
      scrollable: pageScroll(),
    );
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(repository.profile?.stepTarget, 7000);
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Scan meal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try sample meal'));
    await tester.pumpAndSettle();
    final save = find.text('Save meal');
    final saveY = tester.getCenter(save).dy;
    final grams = find.widgetWithText(TextFormField, 'Portion (g)').first;
    await tester.scrollUntilVisible(grams, 120, scrollable: pageScroll());
    await tester.enterText(grams, '100');
    expect(tester.getCenter(save).dy, saveY);
    await tester.scrollUntilVisible(save, 220, scrollable: pageScroll());
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.meals.values.single.kcal, closeTo(344.5, .001));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('345'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await startApp(tester, repository, const FixtureAi());
    expect(find.text('345'), findsOneWidget);
  });

  testWidgets('Dashboard uses the selected day for its totals and meal entry', (
    tester,
  ) async {
    final today = dayOnly(DateTime.now());
    final yesterday = addDays(today, -1);
    final repository = MemoryRepository()
      ..profile = savedProfile
      ..meals['today'] = Meal(
        id: 'today',
        day: today,
        type: 'Lunch',
        portions: const [Portion('Soup', 100, 110)],
      )
      ..meals['earlier'] = Meal(
        id: 'earlier',
        day: yesterday,
        type: 'Dinner',
        portions: const [Portion('Rice bowl', 100, 315)],
      );
    await startApp(tester, repository, const FixtureAi());
    expect(find.text('110'), findsOneWidget);
    final locale = MaterialLocalizations.of(
      tester.element(find.text('Welcome back')),
    );
    await tester.tap(find.bySemanticsLabel(locale.formatFullDate(yesterday)));
    await tester.pumpAndSettle();
    expect(find.text('315'), findsOneWidget);
    expect(find.text('110'), findsNothing);
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();
    final editor = tester.widget<MealEditor>(find.byType(MealEditor));
    expect(editor.start.day, yesterday);
    expect(editor.start.scan, isFalse);
  });

  testWidgets('five tabs fit a narrow phone at enlarged text size', (
    tester,
  ) async {
    final repository = MemoryRepository()..profile = savedProfile;
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await startApp(
      tester,
      repository,
      const FixtureAi(),
      size: const Size(320, 780),
    );
    for (final label in ['Meals', 'Walking', 'AI Coach', 'Profile', 'Home']) {
      final bar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: bar, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    final addMeal = find.text('Add manually');
    await tester.scrollUntilVisible(addMeal, 150, scrollable: pageScroll());
    await tester.pumpAndSettle();
    await tester.tap(addMeal);
    await tester.pumpAndSettle();
    expect(find.byType(MealEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
