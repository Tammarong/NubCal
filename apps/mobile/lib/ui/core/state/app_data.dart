import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/activity_day.dart';
import '../../../domain/models/calendar.dart';
import '../../../domain/models/game.dart';
import '../../../domain/models/meal.dart';
import '../../../domain/models/profile.dart';
import '../../../domain/models/steps.dart';
import '../../../domain/use_cases/game_rules.dart';

// Saved data that more than one ViewModel reads. After a write, the ViewModel
// that made it invalidates the affected provider and every screen follows.

/// The current calendar day. It moves on at midnight and when the app resumes.
class Today extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    final midnight = Timer(
      addDays(dayOnly(now), 1).difference(now),
      ref.invalidateSelf,
    );
    ref.onDispose(midnight.cancel);
    return dayOnly(now);
  }

  void refresh() {
    if (state != dayOnly(DateTime.now())) ref.invalidateSelf();
  }
}

final todayProvider = NotifierProvider<Today, DateTime>(Today.new);

final profileProvider = FutureProvider<Profile?>(
  (ref) => ref.watch(profileRepositoryProvider).loadProfile(),
);

final mealsProvider = FutureProvider.family<List<Meal>, DateTime>(
  (ref, day) => ref.watch(mealRepositoryProvider).mealsFor(day),
);

/// The latest different meals, for logging one again.
final recentMealsProvider = FutureProvider<List<Meal>>((ref) async {
  // Every saved meal invalidates the history.
  ref.watch(mealHistoryProvider);
  final seen = <String>{};
  return [
    for (final meal in await ref.watch(mealRepositoryProvider).recentMeals())
      if (seen.add(
        meal.portions
            .map((item) => '${item.name}|${item.grams}|${item.kcalPer100g}')
            .join('\n'),
      ))
        meal,
  ];
});

final catalogProvider = FutureProvider<List<Food>>(
  (ref) => ref.watch(mealRepositoryProvider).foods(),
);

final stepWeekProvider = FutureProvider<Map<String, StepCount>>((ref) {
  final dates = weekEnding(ref.watch(todayProvider));
  final source = ref.watch(stepsSourceProvider);
  return source.usesFixtures
      ? source.readDays(dates)
      : ref.watch(stepsRepositoryProvider).stepsFor(dates);
});

final mealHistoryProvider = FutureProvider<Map<String, ActivityDay>>(
  (ref) => ref.watch(mealRepositoryProvider).mealHistory(),
);

final stepHistoryProvider = FutureProvider<Map<String, StepCount>>(
  (ref) => ref.watch(stepsSourceProvider).usesFixtures
      ? ref.watch(stepWeekProvider.future)
      : ref.watch(stepsRepositoryProvider).stepHistory(),
);

final gameProgressProvider = FutureProvider<GameProgress>((ref) async {
  final today = ref.watch(todayProvider);
  final stepTarget = ref.watch(
    profileProvider.select((profile) => profile.value?.stepTarget ?? 0),
  );
  final (meals, steps) = await (
    ref.watch(mealHistoryProvider.future),
    ref.watch(stepHistoryProvider.future),
  ).wait;
  return computeGameProgress(
    history: {
      ...meals,
      for (final MapEntry(key: day, value: count) in steps.entries)
        day: (meals[day] ?? const ActivityDay()).withSteps(count.steps),
    },
    today: today,
    stepTarget: stepTarget,
  );
});
