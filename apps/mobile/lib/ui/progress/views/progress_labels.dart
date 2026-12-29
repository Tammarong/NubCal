import 'package:flutter/material.dart';

import '../../../domain/models/game.dart';
import '../../../domain/use_cases/game_rules.dart';

String streakLabel(GameProgress progress) => switch (progress.streak) {
  0 => 'Log a meal to start a streak',
  1 => '1-day streak',
  final days => '$days-day streak',
};

String questTitle(QuestKind kind) => switch (kind) {
  QuestKind.meals => 'Log $mealsWithXpPerDay meals',
  QuestKind.variety => 'Log $varietyFoods different foods',
  QuestKind.walking => 'Reach your step goal',
};

String questRule(QuestKind kind) => switch (kind) {
  QuestKind.meals => '$xpPerMeal XP per meal',
  QuestKind.variety => '$varietyXp XP when done',
  QuestKind.walking => '1 XP per $stepsPerXp steps, up to $maxStepXpPerDay XP',
};

IconData questIcon(QuestKind kind) => switch (kind) {
  QuestKind.meals => Icons.restaurant_rounded,
  QuestKind.variety => Icons.eco_rounded,
  QuestKind.walking => Icons.directions_walk_rounded,
};

IconData achievementIcon(AchievementKind kind) => switch (kind) {
  AchievementKind.firstMeal => Icons.restaurant_rounded,
  AchievementKind.threeDays => Icons.local_fire_department_rounded,
  AchievementKind.sevenDays => Icons.calendar_month_rounded,
  AchievementKind.tenFoods => Icons.eco_rounded,
  AchievementKind.fiftyMeals => Icons.star_rounded,
  AchievementKind.bigWalk => Icons.directions_walk_rounded,
  AchievementKind.hundredThousandSteps => Icons.terrain_rounded,
};
