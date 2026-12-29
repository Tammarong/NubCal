import 'package:sqflite/sqflite.dart';

import '../../domain/models/activity_day.dart';
import '../../domain/models/calendar.dart';
import '../../domain/models/meal.dart';
import '../../domain/repositories/meal_repository.dart';
import 'app_database.dart';

class SqliteMealRepository implements MealRepository {
  const SqliteMealRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<Meal>> mealsFor(DateTime day) =>
      _mealsWhere('m.day = ?', dayKey(day));

  @override
  Future<List<Meal>> recentMeals({int limit = 30}) => _mealsWhere(
    'm.id IN (SELECT id FROM meals ORDER BY id DESC LIMIT ?)',
    limit,
  );

  Future<List<Meal>> _mealsWhere(String condition, Object argument) async {
    final rows = await (await _database.connection).rawQuery(
      '''
      SELECT m.id, m.day, m.type, p.name, p.grams, p.kcal_per_100g
      FROM meals m JOIN portions p ON p.meal_id = m.id
      WHERE $condition
      ORDER BY m.id DESC, p.position
    ''',
      [argument],
    );
    final groups = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      groups.putIfAbsent(row['id'] as String, () => []).add(row);
    }
    return groups.entries.map((entry) {
      final rows = entry.value;
      return Meal(
        id: entry.key,
        day: DateTime.parse(rows.first['day'] as String),
        type: rows.first['type'] as String,
        portions: rows
            .map(
              (row) => Portion(
                row['name'] as String,
                (row['grams'] as num).toDouble(),
                (row['kcal_per_100g'] as num).toDouble(),
              ),
            )
            .toList(),
      );
    }).toList();
  }

  @override
  Future<void> saveMeal(Meal meal) async {
    if (meal.portions.isEmpty ||
        !meal.portions.every((portion) => portion.isValid)) {
      throw ArgumentError('Invalid meal portions');
    }
    await (await _database.connection).transaction((transaction) async {
      await transaction.insert('meals', {
        'id': meal.id,
        'day': dayKey(meal.day),
        'type': meal.type,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      // A successful save freezes the portions and calorie densities for this ID.
      if ((await transaction.query(
        'portions',
        where: 'meal_id = ?',
        whereArgs: [meal.id],
        limit: 1,
      )).isNotEmpty) {
        return;
      }
      final batch = transaction.batch();
      for (final (index, portion) in meal.portions.indexed) {
        batch.insert('portions', {
          'meal_id': meal.id,
          'position': index,
          'name': portion.name,
          'grams': portion.grams,
          'kcal_per_100g': portion.kcalPer100g,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<Food>> foods() async =>
      (await (await _database.connection).query('foods', orderBy: 'name'))
          .map(
            (row) => Food(
              row['name'] as String,
              (row['kcal_per_100g'] as num).toDouble(),
            ),
          )
          .toList();

  @override
  Future<Map<String, ActivityDay>> mealHistory() async {
    final rows = await (await _database.connection).rawQuery('''
      SELECT m.day, m.id, p.name
      FROM meals m JOIN portions p ON p.meal_id = m.id
    ''');
    final meals = <String, Set<String>>{};
    final foods = <String, Set<String>>{};
    for (final row in rows) {
      final day = row['day'] as String;
      meals.putIfAbsent(day, () => {}).add(row['id'] as String);
      // SQLite only lower-cases ASCII, so names are normalized here.
      foods
          .putIfAbsent(day, () => {})
          .add((row['name'] as String).trim().toLowerCase());
    }
    return {
      for (final MapEntry(key: day, value: ids) in meals.entries)
        day: ActivityDay(meals: ids.length, foods: foods[day]!),
    };
  }
}
