import 'package:sqflite/sqflite.dart';

import 'starter_foods.dart';

/// Opens the on-device database and owns its schema and migrations.
class AppDatabase {
  AppDatabase() : connection = _open();

  final Future<Database> connection;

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

  Future<void> close() async => (await connection).close();
}
