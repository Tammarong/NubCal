import '../../domain/services/meal_photo_source.dart';

/// How the meal editor was opened.
class MealStart {
  const MealStart({required this.day, this.scan = false, this.photo});

  final DateTime day;
  final bool scan;

  /// A photo recovered after Android closed the app during capture.
  final MealPhoto? photo;
}
