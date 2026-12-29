import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/data/fixtures/fixture_ai.dart';
import 'package:nubcal/domain/models/calendar.dart';
import 'package:nubcal/domain/models/local_id.dart';
import 'package:nubcal/domain/models/meal.dart';
import 'package:nubcal/ui/core/format.dart';
import 'package:nubcal/ui/meals/views/meal_editor.dart';

import '../support/harness.dart';

void main() {
  testWidgets('set up, correct a sample meal, save and reopen Home', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await startApp(tester, repository, const FixtureAi());
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Your Journey'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save and continue'),
      100,
      scrollable: pageScroll(),
    );
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(repository.profile?.stepTarget, 7000);
    expect(find.text('Welcome back'), findsOneWidget);
    await addByPhoto(tester);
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
    await tester.scrollUntilVisible(
      find.text('Breakfast'),
      100,
      scrollable: pageScroll(),
    );
    await tester.tap(find.text('Breakfast'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text Only'));
    await tester.pumpAndSettle();
    final editor = tester.widget<MealEditor>(find.byType(MealEditor));
    expect(editor.start.day, yesterday);
    expect(editor.start.usesPhoto, isFalse);
    expect(find.text('Breakfast'), findsOneWidget);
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
    for (final label in ['Meals', 'Walking', 'Profile', 'Home', 'AI Coach']) {
      await openTab(tester, label);
      expect(tester.takeException(), isNull);
    }
    // Back leaves the Coach for Home instead of closing the app.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await nextGlobePage(tester);
    await nextGlobePage(tester);
    expect(tester.takeException(), isNull);
    await openTab(tester, 'Add meal');
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Text Only'));
    await tester.tap(find.text('Text Only'));
    await tester.pumpAndSettle();
    expect(find.byType(MealEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a logged meal opens its details and can be logged again', (
    tester,
  ) async {
    final today = dayOnly(DateTime.now());
    final repository = MemoryRepository()..profile = savedProfile;
    final meal = Meal(
      id: newLocalId(),
      day: today,
      type: 'Lunch',
      portions: const [Portion('Rice', 200, 130), Portion('Tofu', 100, 76)],
    );
    repository.meals[meal.id] = meal;
    await startApp(tester, repository, const FixtureAi());
    final tile = find.text('Rice • Tofu');
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(find.text(formatTime(meal.loggedAt!)), findsOneWidget);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Lunch Details'), findsOneWidget);
    // 336 of the 2,100 kcal target.
    expect(find.textContaining('about 16%'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openTab(tester, 'Add meal');
    await tester.tap(find.text('From Past Meals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rice • Tofu').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save meal'));
    await tester.pumpAndSettle();
    expect(repository.meals, hasLength(2));
    expect(repository.meals.values.last.kcal, meal.kcal);
    expect(repository.meals.values.last.id, isNot(meal.id));
  });

  testWidgets('welcome pages and details fit a narrow phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const size = Size(320, 640);
    final repository = MemoryRepository();
    await startApp(tester, repository, const FixtureAi(), size: size);
    for (final label in ['Get Started', 'Start Your Journey']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
    repository.profile = savedProfile;
    final meal = mealOn(0, 'meal', foods: ['Rice', 'Tofu', 'Egg', 'Fish']);
    repository.meals[meal.id] = meal;
    await startApp(tester, repository, const FixtureAi(), size: size);
    final tile = find.textContaining('Rice •');
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Lunch Details'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Of target'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
}
