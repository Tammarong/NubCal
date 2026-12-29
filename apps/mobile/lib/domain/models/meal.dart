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
