import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/data/fixtures/fixture_ai.dart';
import 'package:nubcal/di/dependencies.dart';
import 'package:nubcal/domain/models/calendar.dart';
import 'package:nubcal/domain/models/meal.dart';
import 'package:nubcal/domain/models/steps.dart';
import 'package:nubcal/domain/services/steps_source.dart';
import 'package:nubcal/ui/core/state/app_data.dart';
import 'package:nubcal/ui/meals/view_models/meal_editor_view_model.dart';
import 'package:nubcal/ui/progress/views/progress_screen.dart';
import 'package:nubcal/ui/walking/view_models/walking_view_model.dart';

import '../support/harness.dart';

class _Steps implements StepsSource {
  _Steps(this.today);

  final int today;
  bool fail = false;

  @override
  bool get usesFixtures => false;

  @override
  Future<WalkingAccess> access({required bool request}) async =>
      WalkingAccess.allowed;

  @override
  Future<Map<String, StepCount>> readDays(List<DateTime> days) async {
    if (fail) throw StateError('No steps');
    return {dayKey(days.last): StepCount(today)};
  }
}

void main() {
  testWidgets('Home opens Progress with quests and medals', (tester) async {
    final repository = MemoryRepository()..profile = savedProfile;
    for (var day = 0; day < 3; day++) {
      final meal = mealOn(day, 'meal-$day');
      repository.meals[meal.id] = meal;
    }
    await startApp(tester, repository, const FixtureAi(), steps: _Steps(8000));
    await nextGlobePage(tester);
    await nextGlobePage(tester);
    expect(find.text('Level 1 · Seedling'), findsOneWidget);
    expect(find.text('3-day streak'), findsOneWidget);
    // The globe is its own button and must not absorb the text around it.
    expect(
      tester.getSemantics(find.text('3-day streak')).label,
      isNot(contains('Today')),
    );
    await tester.tap(find.text('3-day streak'));
    await tester.pumpAndSettle();
    expect(find.byType(ProgressScreen), findsOneWidget);
    // Opening Progress synced 8,000 steps: 30 + 40 XP.
    expect(find.text('70 of 100 XP to level 2'), findsOneWidget);
    expect(find.text('+40 XP'), findsOneWidget);
    expect(find.text('2 of 7 earned'), findsOneWidget);
  });

  testWidgets('Progress fits a narrow phone at enlarged text size', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MemoryRepository()..profile = savedProfile;
    await startApp(
      tester,
      repository,
      const FixtureAi(),
      size: const Size(320, 780),
    );
    await nextGlobePage(tester);
    await nextGlobePage(tester);
    final card = find.textContaining('Level 2');
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(ProgressScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Trailblazer'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProgressScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved meal that reaches a new level is celebrated once', (
    tester,
  ) async {
    final repository = MemoryRepository()..profile = savedProfile;
    for (var index = 0; index < 9; index++) {
      final meal = mealOn(index + 2, 'meal-$index');
      repository.meals[meal.id] = meal;
    }
    await startApp(tester, repository, const FixtureAi(), steps: _Steps(0));
    await nextGlobePage(tester);
    await nextGlobePage(tester);
    expect(find.text('Level 1 · Seedling'), findsOneWidget);
    await addByPhoto(tester);
    await tester.tap(find.text('Try sample meal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save meal'));
    await tester.pumpAndSettle();
    expect(find.text('Level 2'), findsOneWidget);
    expect(find.text('Your plant grew. New stage: Sprout.'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Level 2'), findsNothing);
    expect(find.text('Level 2 · Sprout'), findsOneWidget);
  });

  group('ViewModels', () {
    late MemoryRepository repository;
    late _Steps steps;
    late ProviderContainer container;

    setUp(() {
      repository = MemoryRepository()..profile = savedProfile;
      steps = _Steps(5000);
      container = ProviderContainer(
        overrides: [
          profileRepositoryProvider.overrideWithValue(repository),
          mealRepositoryProvider.overrideWithValue(repository),
          stepsRepositoryProvider.overrideWithValue(repository),
          stepsSourceProvider.overrideWithValue(steps),
          aiServiceProvider.overrideWithValue(const FixtureAi()),
        ],
      );
      addTearDown(container.dispose);
    });

    test(
      'meal editor rejects unfinished foods and reports earned XP',
      () async {
        final provider = mealEditorViewModelProvider('new-meal');
        container.listen(provider, (_, _) {});
        final editor = container.read(provider.notifier);
        final today = container.read(todayProvider);
        expect(await editor.save(today), isNull);
        expect(container.read(provider).error, startsWith('Complete the name'));
        expect(repository.meals, isEmpty);

        final id = container.read(provider).foods.single.id;
        editor
          ..typeFood(id, name: 'Soup', grams: '250,5')
          ..chooseFromCatalog(id, const Food('Tofu', 76));
        final food = container.read(provider).foods.single;
        expect(food.id, isNot(id), reason: 'the fields must be refilled');
        expect((food.name, food.grams, food.density), ('Tofu', '250,5', '76'));
        expect(container.read(provider).totalKcal, 190);

        expect(await editor.save(today), 10);
        expect(await editor.save(today), 0, reason: 'same meal, no more XP');
        expect(repository.meals.keys, ['new-meal']);
      },
    );

    test('walking keeps access after a failed refresh', () async {
      container.listen(walkingViewModelProvider, (_, _) {});
      final walking = container.read(walkingViewModelProvider.notifier);
      steps.fail = true;
      await walking.refresh(request: false);
      var state = container.read(walkingViewModelProvider);
      expect(state.access, WalkingAccess.allowed);
      expect(state.error, isNotNull);
      expect(state.isRefreshing, isFalse);

      steps.fail = false;
      await container
          .read(walkingViewModelProvider.notifier)
          .refresh(request: false);
      await container.read(stepWeekProvider.future);
      state = container.read(walkingViewModelProvider);
      expect(state.error, isNull);
      expect(state.todaySteps?.steps, 5000);
    });
  });
}
