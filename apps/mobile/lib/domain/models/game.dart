/// How the 3D plant looks. It only ever grows.
enum PlantStage {
  seedling('Seedling', 1),
  sprout('Sprout', 2),
  sapling('Sapling', 4),
  flowering('Flowering', 7),
  flourishing('Flourishing', 10);

  const PlantStage(this.label, this.fromLevel);

  final String label;
  final int fromLevel;

  static PlantStage forLevel(int level) =>
      values.lastWhere((stage) => level >= stage.fromLevel);
}

enum QuestKind { meals, variety, walking }

class Quest {
  const Quest({
    required this.kind,
    required this.current,
    required this.goal,
    required this.xp,
  });

  final QuestKind kind;
  final int current;
  final int goal;

  /// XP earned from this activity so far today.
  final int xp;

  bool get isDone => current >= goal;
  double get fraction => goal <= 0 ? 0 : (current / goal).clamp(0.0, 1.0);
}

enum AchievementKind {
  firstMeal('First bite', 'Log your first meal', 1),
  threeDays('Warming up', 'Log meals 3 days in a row', 3),
  sevenDays('Steady week', 'Log meals 7 days in a row', 7),
  tenFoods('Colorful plate', 'Log 10 different foods', 10),
  fiftyMeals('Regular', 'Log 50 meals', 50),
  bigWalk('Long walk', 'Walk 10,000 steps in a day', 10000),
  hundredThousandSteps('Trailblazer', 'Walk 100,000 steps in total', 100000);

  const AchievementKind(this.title, this.description, this.goal);

  final String title;
  final String description;
  final int goal;
}

class Achievement {
  const Achievement(this.kind, this.current);

  final AchievementKind kind;
  final int current;

  bool get isEarned => current >= kind.goal;
  double get fraction => (current / kind.goal).clamp(0.0, 1.0);
}

class GameProgress {
  const GameProgress({
    required this.totalXp,
    required this.level,
    required this.levelStartXp,
    required this.nextLevelXp,
    required this.streak,
    required this.bestStreak,
    required this.loggedToday,
    required this.quests,
    required this.achievements,
  });

  final int totalXp;
  final int level;
  final int levelStartXp;
  final int nextLevelXp;
  final int streak;
  final int bestStreak;
  final bool loggedToday;
  final List<Quest> quests;
  final List<Achievement> achievements;

  PlantStage get stage => PlantStage.forLevel(level);
  int get xpInLevel => totalXp - levelStartXp;
  int get xpForLevel => nextLevelXp - levelStartXp;
  double get levelFraction => (xpInLevel / xpForLevel).clamp(0.0, 1.0);
  int get earnedCount => achievements.where((item) => item.isEarned).length;
}
