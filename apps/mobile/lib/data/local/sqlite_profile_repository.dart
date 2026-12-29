import 'package:sqflite/sqflite.dart';

import '../../domain/models/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import 'app_database.dart';

class SqliteProfileRepository implements ProfileRepository {
  const SqliteProfileRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Profile?> loadProfile() async {
    final rows = await (await _database.connection).query('profile', limit: 1);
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
    await (await _database.connection).insert('profile', {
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
}
