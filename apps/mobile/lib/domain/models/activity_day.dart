/// What was recorded on one calendar day, reduced to what the game rules need.
class ActivityDay {
  const ActivityDay({this.meals = 0, this.foods = const {}, this.steps = 0});

  final int meals;

  /// Distinct food names, trimmed and lower-cased.
  final Set<String> foods;
  final int steps;

  ActivityDay withSteps(int steps) =>
      ActivityDay(meals: meals, foods: foods, steps: steps);
}
