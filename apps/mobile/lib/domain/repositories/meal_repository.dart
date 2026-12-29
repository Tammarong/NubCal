import '../models/activity_day.dart';
import '../models/meal.dart';

abstract interface class MealRepository {
  Future<List<Meal>> mealsFor(DateTime day);
  Future<void> saveMeal(Meal meal);
  Future<List<Food>> foods();

  /// Every day with a logged meal, keyed by `dayKey`, without step counts.
  Future<Map<String, ActivityDay>> mealHistory();
}
