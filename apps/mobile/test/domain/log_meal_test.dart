import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/domain/models/activity_day.dart';
import 'package:nubcal/domain/use_cases/log_meal.dart';

import '../support/harness.dart';

class _BrokenHistory extends MemoryRepository {
  @override
  Future<Map<String, ActivityDay>> mealHistory() => throw StateError('Broken');
}

void main() {
  test('XP includes the variety bonus and stops at the daily cap', () async {
    final log = LogMeal(MemoryRepository());
    expect(await log(mealOn(0, 'a', foods: ['Rice', 'Egg'])), 10);
    expect(await log(mealOn(0, 'b', foods: ['Tofu'])), 25);
    expect(await log(mealOn(0, 'c')), 10);
    expect(await log(mealOn(0, 'd')), 0);
  });

  test('a meal is saved even when points cannot be counted', () async {
    final repository = _BrokenHistory();
    expect(await LogMeal(repository)(mealOn(0, 'a')), 0);
    expect(repository.meals.keys, ['a']);
  });
}
