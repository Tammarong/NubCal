import 'package:sqflite/sqflite.dart';

import '../../domain/models/calendar.dart';
import '../../domain/models/steps.dart';
import '../../domain/repositories/steps_repository.dart';
import 'app_database.dart';

class SqliteStepsRepository implements StepsRepository {
  const SqliteStepsRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Map<String, StepCount>> stepsFor(List<DateTime> dates) async {
    if (dates.isEmpty) return {};
    final keys = dates.map(dayKey).toList();
    final rows = await (await _database.connection).query(
      'steps',
      where: "day IN (${List.filled(keys.length, '?').join(',')})",
      whereArgs: keys,
    );
    return _toCounts(rows);
  }

  @override
  Future<void> saveSteps(Map<String, StepCount> newSteps) async {
    final batch = (await _database.connection).batch();
    for (final entry in newSteps.entries) {
      batch.insert('steps', {
        'day': entry.key,
        'count': entry.value.steps,
        'distance_meters': entry.value.distanceMeters,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<Map<String, StepCount>> stepHistory() async =>
      _toCounts(await (await _database.connection).query('steps'));

  Map<String, StepCount> _toCounts(List<Map<String, Object?>> rows) => {
    for (final row in rows)
      row['day'] as String: StepCount(
        row['count'] as int,
        distanceMeters: (row['distance_meters'] as num?)?.toDouble(),
      ),
  };
}
