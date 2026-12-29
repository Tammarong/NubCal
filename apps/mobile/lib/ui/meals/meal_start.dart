import '../../domain/models/meal.dart';
import '../../domain/services/meal_photo_source.dart';

/// How a new meal's foods are entered.
enum MealMethod { camera, gallery, text }

/// How the meal editor was opened.
class MealStart {
  const MealStart({
    required this.day,
    this.type,
    this.method = MealMethod.text,
    this.photo,
    this.copyOf,
  });

  final DateTime day;

  /// Breakfast, lunch and so on, when the user picked one first.
  final String? type;
  final MealMethod method;

  /// A photo recovered after Android closed the app during capture.
  final MealPhoto? photo;

  /// A meal logged before, to log again.
  final Meal? copyOf;

  bool get usesPhoto => photo != null || method != MealMethod.text;
}
