import 'dart:math';

import '../models/activity_day.dart';
import '../models/calendar.dart';
import '../models/game.dart';

const xpPerMeal = 10;
const mealsWithXpPerDay = 3;
const varietyFoods = 3;
const varietyXp = 15;
const stepsPerXp = 200;
const maxStepXpPerDay = 50;

int mealXp(ActivityDay day) => min(day.meals, mealsWithXpPerDay) * xpPerMeal;

int foodVarietyXp(ActivityDay day) =>
    day.foods.length >= varietyFoods ? varietyXp : 0;

int stepXp(ActivityDay day) => min(day.steps ~/ stepsPerXp, maxStepXpPerDay);

int dayXp(ActivityDay day) => mealXp(day) + foodVarietyXp(day) + stepXp(day);

/// Total XP at which [level] starts: 0, 100, 300, 600, 1000…
int xpAtLevel(int level) => 50 * level * (level - 1);

int levelForXp(int xp) {
  var level = 1;
  while (xp >= xpAtLevel(level + 1)) {
    level++;
  }
  return level;
}

/// Works out the whole game state from the user's own log.
///
/// Nothing is stored, so points can't be awarded twice or drift from the log.
/// The rules reward logging, variety and walking. They deliberately ignore
/// calories: eating less must never earn anything.
GameProgress computeGameProgress({
  required Map<String, ActivityDay> history,
  required DateTime today,
  required int stepTarget,
}) {
  final todayKey = dayKey(today);
  final current = history[todayKey] ?? const ActivityDay();
  bool logged(DateTime day) => (history[dayKey(day)]?.meals ?? 0) > 0;

  // Today still counts as open, so an unlogged today doesn't end the streak.
  final loggedToday = current.meals > 0;
  var streak = 0;
  var cursor = loggedToday ? dayOnly(today) : addDays(today, -1);
  while (logged(cursor)) {
    streak++;
    cursor = addDays(cursor, -1);
  }

  var bestStreak = 0;
  var run = 0;
  DateTime? previous;
  final loggedDays =
      history.entries
          .where((entry) => entry.value.meals > 0)
          .map((entry) => DateTime.parse(entry.key))
          .toList()
        ..sort();
  for (final day in loggedDays) {
    run = previous != null && addDays(previous, 1) == day ? run + 1 : 1;
    bestStreak = max(bestStreak, run);
    previous = day;
  }

  var totalXp = 0;
  var meals = 0;
  var steps = 0;
  var mostSteps = 0;
  final foods = <String>{};
  for (final day in history.values) {
    totalXp += dayXp(day);
    meals += day.meals;
    steps += day.steps;
    mostSteps = max(mostSteps, day.steps);
    foods.addAll(day.foods);
  }
  final level = levelForXp(totalXp);

  return GameProgress(
    totalXp: totalXp,
    level: level,
    levelStartXp: xpAtLevel(level),
    nextLevelXp: xpAtLevel(level + 1),
    streak: streak,
    bestStreak: bestStreak,
    loggedToday: loggedToday,
    quests: [
      Quest(
        kind: QuestKind.meals,
        current: current.meals,
        goal: mealsWithXpPerDay,
        xp: mealXp(current),
      ),
      Quest(
        kind: QuestKind.variety,
        current: current.foods.length,
        goal: varietyFoods,
        xp: foodVarietyXp(current),
      ),
      Quest(
        kind: QuestKind.walking,
        current: current.steps,
        goal: stepTarget,
        xp: stepXp(current),
      ),
    ],
    achievements: [
      for (final kind in AchievementKind.values)
        Achievement(kind, switch (kind) {
          AchievementKind.firstMeal || AchievementKind.fiftyMeals => meals,
          AchievementKind.threeDays || AchievementKind.sevenDays => bestStreak,
          AchievementKind.tenFoods => foods.length,
          AchievementKind.bigWalk => mostSteps,
          AchievementKind.hundredThousandSteps => steps,
        }),
    ],
  );
}

/// What is worth celebrating between two moments, or null for nothing.
typedef Milestone = ({int? newLevel, List<AchievementKind> achievements});

Milestone? milestoneBetween(GameProgress before, GameProgress after) {
  final had = {
    for (final item in before.achievements)
      if (item.isEarned) item.kind,
  };
  final earned = [
    for (final item in after.achievements)
      if (item.isEarned && !had.contains(item.kind)) item.kind,
  ];
  final newLevel = after.level > before.level ? after.level : null;
  return newLevel == null && earned.isEmpty
      ? null
      : (newLevel: newLevel, achievements: earned);
}
