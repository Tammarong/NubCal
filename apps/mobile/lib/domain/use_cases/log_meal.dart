import '../models/activity_day.dart';
import '../models/calendar.dart';
import '../models/meal.dart';
import '../repositories/meal_repository.dart';
import 'game_rules.dart';

/// Saves a meal and returns the XP it earned.
class LogMeal {
  const LogMeal(this._repository);

  final MealRepository _repository;

  Future<int> call(Meal meal) async {
    final before = await _dayXp(meal.day);
    await _repository.saveMeal(meal);
    final after = await _dayXp(meal.day);
    return before == null || after == null ? 0 : after - before;
  }

  /// Points are a bonus: failing to count them must never block a save.
  Future<int?> _dayXp(DateTime day) async {
    try {
      final history = await _repository.mealHistory();
      return dayXp(history[dayKey(day)] ?? const ActivityDay());
    } catch (_) {
      return null;
    }
  }
}
