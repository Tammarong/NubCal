import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/domain/models/activity_day.dart';
import 'package:nubcal/domain/models/calendar.dart';
import 'package:nubcal/domain/models/game.dart';
import 'package:nubcal/domain/use_cases/game_rules.dart';

final _today = DateTime(2026, 3, 2);

GameProgress _progress(
  Map<int, ActivityDay> daysAgo, {
  int stepTarget = 7000,
}) => computeGameProgress(
  history: {
    for (final MapEntry(key: ago, value: day) in daysAgo.entries)
      dayKey(addDays(_today, -ago)): day,
  },
  today: _today,
  stepTarget: stepTarget,
);

void main() {
  const meal = ActivityDay(meals: 1, foods: {'rice'});

  test('an empty log starts at level 1 with nothing earned', () {
    final progress = _progress({});
    expect(progress.level, 1);
    expect(progress.totalXp, 0);
    expect(progress.streak, 0);
    expect(progress.earnedCount, 0);
    expect(progress.stage, PlantStage.seedling);
    expect(progress.levelFraction, 0);
  });

  test('daily XP is capped for meals and steps', () {
    expect(dayXp(const ActivityDay(meals: 2, steps: 1999)), 29);
    expect(
      dayXp(const ActivityDay(meals: 9, foods: {'a', 'b', 'c'}, steps: 90000)),
      30 + 15 + 50,
    );
  });

  test('levels change exactly at their thresholds', () {
    expect([0, 99, 100, 299, 300, 599, 600].map(levelForXp), [
      1,
      1,
      2,
      2,
      3,
      3,
      4,
    ]);
    expect(PlantStage.forLevel(3), PlantStage.sprout);
    expect(PlantStage.forLevel(4), PlantStage.sapling);
    expect(PlantStage.forLevel(50), PlantStage.flourishing);
  });

  test('an unlogged today keeps the streak open, a missed day ends it', () {
    expect(_progress({1: meal, 2: meal}).streak, 2);
    expect(_progress({0: meal, 1: meal, 2: meal}).streak, 3);
    expect(_progress({2: meal, 3: meal}).streak, 0);
    // The run crosses the end of February.
    final broken = _progress({0: meal, 2: meal, 3: meal, 4: meal, 5: meal});
    expect(broken.streak, 1);
    expect(broken.bestStreak, 4);
  });

  test('walking alone earns XP but never a meal streak', () {
    final progress = _progress({0: const ActivityDay(steps: 10000)});
    expect(progress.streak, 0);
    expect(progress.bestStreak, 0);
    expect(progress.totalXp, 50);
    expect(
      progress.achievements
          .where((item) => item.isEarned)
          .map((item) => item.kind),
      [AchievementKind.bigWalk],
    );
  });

  test('changing the step target never changes XP or medals', () {
    final days = {0: const ActivityDay(steps: 6000)};
    final easy = _progress(days, stepTarget: 5000);
    final hard = _progress(days, stepTarget: 12000);
    expect(easy.quests.last.isDone, isTrue);
    expect(hard.quests.last.isDone, isFalse);
    expect(easy.totalXp, hard.totalXp);
    expect(easy.earnedCount, hard.earnedCount);
  });

  test('a milestone reports only what is new', () {
    final before = _progress({1: meal, 2: meal});
    final after = _progress({0: meal, 1: meal, 2: meal});
    final milestone = milestoneBetween(before, after)!;
    expect(milestone.newLevel, isNull);
    expect(milestone.achievements, [AchievementKind.threeDays]);
    expect(milestoneBetween(after, after), isNull);
  });
}
