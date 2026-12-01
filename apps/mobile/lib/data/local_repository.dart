import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';
import '../domain/ports.dart';

class SqliteRepository implements NubCalRepository {
  SqliteRepository() : _db = _open();

  final Future<Database> _db;

  static Future<Database> _open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      '$directory/nubcal.sqlite',
      version: 3,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY CHECK(id = 1),
            goal TEXT NOT NULL, activity TEXT NOT NULL, preference TEXT NOT NULL,
            step_target INTEGER NOT NULL, calorie_target INTEGER,
            weight_kg REAL, height_cm REAL, age_years INTEGER, energy_sex TEXT,
            share_profile_with_coach INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE meals (
            id TEXT PRIMARY KEY, day TEXT NOT NULL, type TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX meals_day ON meals(day)');
        await db.execute('''
          CREATE TABLE portions (
            meal_id TEXT NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
            position INTEGER NOT NULL,
            name TEXT NOT NULL, grams REAL NOT NULL, kcal_per_100g REAL NOT NULL,
            PRIMARY KEY(meal_id, position)
          )
        ''');
        await db.execute('''
          CREATE TABLE foods (name TEXT PRIMARY KEY, kcal_per_100g REAL NOT NULL)
        ''');
        await db.execute('''
          CREATE TABLE steps (
            day TEXT PRIMARY KEY, count INTEGER NOT NULL, distance_meters REAL
          )
        ''');
        await _createCoachHistory(db);
        final batch = db.batch();
        for (final food in starterFoods) {
          batch.insert('foods', {
            'name': food.name,
            'kcal_per_100g': food.kcalPer100g,
          });
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE profile ADD COLUMN weight_kg REAL');
          await db.execute('ALTER TABLE profile ADD COLUMN height_cm REAL');
          await db.execute('ALTER TABLE profile ADD COLUMN age_years INTEGER');
          await db.execute('ALTER TABLE profile ADD COLUMN energy_sex TEXT');
          await db.execute(
            'ALTER TABLE profile ADD COLUMN share_profile_with_coach '
            'INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 3) await _createCoachHistory(db);
      },
    );
  }

  static Future<void> _createCoachHistory(Database db) async {
    await db.execute('''
      CREATE TABLE coach_chats (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        exchanges TEXT NOT NULL,
        pending_prompt TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX coach_chats_recent ON coach_chats(updated_at DESC, id DESC)',
    );
  }

  @override
  Future<Profile?> loadProfile() async {
    final rows = await (await _db).query('profile', limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.single;
    return Profile(
      goal: row['goal'] as String,
      activity: row['activity'] as String,
      foodPreference: row['preference'] as String,
      stepTarget: row['step_target'] as int,
      calorieTarget: row['calorie_target'] as int?,
      weightKg: (row['weight_kg'] as num?)?.toDouble(),
      heightCm: (row['height_cm'] as num?)?.toDouble(),
      ageYears: row['age_years'] as int?,
      energySex: switch (row['energy_sex']) {
        'female' => EnergySex.female,
        'male' => EnergySex.male,
        _ => null,
      },
      shareProfileWithCoach: row['share_profile_with_coach'] == 1,
    );
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    await (await _db).insert('profile', {
      'id': 1,
      'goal': profile.goal,
      'activity': profile.activity,
      'preference': profile.foodPreference,
      'step_target': profile.stepTarget,
      'calorie_target': profile.calorieTarget,
      'weight_kg': profile.weightKg,
      'height_cm': profile.heightCm,
      'age_years': profile.ageYears,
      'energy_sex': profile.energySex?.name,
      'share_profile_with_coach': profile.shareProfileWithCoach ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<Meal>> mealsFor(DateTime day) async {
    final rows = await (await _db).rawQuery(
      '''
      SELECT m.id, m.day, m.type, p.name, p.grams, p.kcal_per_100g
      FROM meals m JOIN portions p ON p.meal_id = m.id
      WHERE m.day = ?
      ORDER BY m.id DESC, p.position
    ''',
      [dayKey(day)],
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
    await (await _db).transaction((transaction) async {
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
      (await (await _db).query('foods', orderBy: 'name'))
          .map(
            (row) => Food(
              row['name'] as String,
              (row['kcal_per_100g'] as num).toDouble(),
            ),
          )
          .toList();

  @override
  Future<Map<String, StepCount>> stepsFor(List<DateTime> dates) async {
    if (dates.isEmpty) return {};
    final keys = dates.map(dayKey).toList();
    final rows = await (await _db).query(
      'steps',
      where: "day IN (${List.filled(keys.length, '?').join(',')})",
      whereArgs: keys,
    );
    return {
      for (final row in rows)
        row['day'] as String: StepCount(
          row['count'] as int,
          distanceMeters: (row['distance_meters'] as num?)?.toDouble(),
        ),
    };
  }

  @override
  Future<void> saveSteps(Map<String, StepCount> newSteps) async {
    final batch = (await _db).batch();
    for (final entry in newSteps.entries) {
      batch.insert('steps', {
        'day': entry.key,
        'count': entry.value.steps,
        'distance_meters': entry.value.distanceMeters,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  CoachChatInfo _coachInfo(Map<String, Object?> row) => CoachChatInfo(
    row['id'] as String,
    row['title'] as String,
    DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
  );

  @override
  Future<List<CoachChatInfo>> listCoachChats() async {
    final rows = await (await _db).query(
      'coach_chats',
      columns: ['id', 'title', 'updated_at'],
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(_coachInfo).toList();
  }

  @override
  Future<CoachChat?> loadCoachChat(String id) async {
    final rows = await (await _db).query(
      'coach_chats',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    final exchanges = jsonDecode(row['exchanges'] as String) as List<dynamic>;
    return CoachChat(
      _coachInfo(row),
      exchanges: [
        for (final exchange in exchanges)
          (
            prompt: exchange['prompt'] as String,
            reply: exchange['reply'] as String,
            usedProfile: exchange['usedProfile'] as bool,
          ),
      ],
      pendingPrompt: row['pending_prompt'] as String?,
    );
  }

  @override
  Future<void> saveCoachChat(CoachChat chat) async {
    await (await _db).insert('coach_chats', {
      'id': chat.info.id,
      'title': chat.info.title,
      'updated_at': chat.info.updatedAt.millisecondsSinceEpoch,
      'exchanges': jsonEncode([
        for (final exchange in chat.exchanges)
          {
            'prompt': exchange.prompt,
            'reply': exchange.reply,
            'usedProfile': exchange.usedProfile,
          },
      ]),
      'pending_prompt': chat.pendingPrompt,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteCoachChat(String id) async {
    await (await _db).delete('coach_chats', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> close() async => (await _db).close();
}

// Small, approximate starter estimates per 100 g (cooked or ready to eat).
// Users can replace the estimate with a product label or recipe value.
const starterFoods = [
  Food('Banana', 89),
  Food('Boiled egg', 155),
  Food('Chicken breast', 165),
  Food('Cooked jasmine rice', 130),
  Food('Cucumber', 15),
  Food('Fried egg', 196),
  Food('Grilled pork', 242),
  Food('Mixed vegetables', 50),
  Food('Papaya', 43),
  Food('Plain yogurt', 61),
  Food('Shrimp', 99),
  Food('Steamed fish', 128),
  Food('Stir-fried basil chicken', 195),
  Food('Tofu', 76),
];
