import 'calendar.dart';
import 'local_id.dart';

class Portion {
  const Portion(this.name, this.grams, this.kcalPer100g);

  final String name;
  final double grams;
  final double kcalPer100g;

  bool get isValid =>
      name.trim().isNotEmpty &&
      name.length <= 100 &&
      grams.isFinite &&
      grams > 0 &&
      grams <= 5000 &&
      kcalPer100g.isFinite &&
      kcalPer100g >= 0 &&
      kcalPer100g <= 1000;

  double get kcal => grams * kcalPer100g / 100;
}

class Meal {
  Meal({
    required this.id,
    required this.day,
    required this.type,
    required List<Portion> portions,
  }) : portions = List.unmodifiable(portions);

  final String id;
  final DateTime day;
  final String type;
  final List<Portion> portions;

  double get kcal => portions.fold(0, (sum, item) => sum + item.kcal);

  double get grams => portions.fold(0, (sum, item) => sum + item.grams);

  /// The time of day the meal was logged, or null if it was added on another
  /// day, when that time says nothing about the meal.
  DateTime? get loggedAt {
    final time = localIdTime(id);
    return time != null && dayOnly(time) == dayOnly(day) ? time : null;
  }
}

class Food {
  const Food(this.name, this.kcalPer100g);

  final String name;
  final double kcalPer100g;
}

class FoodEstimate {
  const FoodEstimate(this.name, this.grams);

  final String name;
  final double grams;
}
