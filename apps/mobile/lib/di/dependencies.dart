import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/device/device_photo_source.dart';
import '../data/device/health_connect.dart';
import '../data/fixtures/fixture_ai.dart';
import '../data/fixtures/fixture_steps.dart';
import '../data/local/app_database.dart';
import '../data/local/sqlite_coach_repository.dart';
import '../data/local/sqlite_meal_repository.dart';
import '../data/local/sqlite_profile_repository.dart';
import '../data/local/sqlite_steps_repository.dart';
import '../data/remote/gemini_proxy.dart';
import '../data/remote/offline_ai.dart';
import '../domain/repositories/coach_repository.dart';
import '../domain/repositories/meal_repository.dart';
import '../domain/repositories/profile_repository.dart';
import '../domain/repositories/steps_repository.dart';
import '../domain/services/ai_service.dart';
import '../domain/services/meal_photo_source.dart';
import '../domain/services/steps_source.dart';
import '../domain/use_cases/log_meal.dart';
import '../domain/use_cases/sync_steps.dart';

// The only file that knows which implementation stands behind each contract.
// Tests override these providers.

final _databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SqliteProfileRepository(ref.watch(_databaseProvider)),
);

final mealRepositoryProvider = Provider<MealRepository>(
  (ref) => SqliteMealRepository(ref.watch(_databaseProvider)),
);

final stepsRepositoryProvider = Provider<StepsRepository>(
  (ref) => SqliteStepsRepository(ref.watch(_databaseProvider)),
);

final coachRepositoryProvider = Provider<CoachRepository>(
  (ref) => SqliteCoachRepository(ref.watch(_databaseProvider)),
);

final mealPhotoSourceProvider = Provider<MealPhotoSource>(
  (ref) => DevicePhotoSource(),
);

final stepsSourceProvider = Provider<StepsSource>((ref) {
  if (kDebugMode && const bool.fromEnvironment('NUBCAL_FIXTURE_STEPS')) {
    return const FixtureSteps();
  }
  return const HealthConnect();
});

final syncStepsProvider = Provider<SyncSteps>(
  (ref) => SyncSteps(
    ref.watch(stepsSourceProvider),
    ref.watch(stepsRepositoryProvider),
  ),
);

final logMealProvider = Provider<LogMeal>(
  (ref) => LogMeal(ref.watch(mealRepositoryProvider)),
);

final aiServiceProvider = Provider<AiService>((ref) {
  const configured = String.fromEnvironment('NUBCAL_API_ORIGIN');
  final origin = Uri.tryParse(configured);
  if (kDebugMode &&
      origin != null &&
      origin.scheme == 'http' &&
      (origin.host == '127.0.0.1' || origin.host == 'localhost') &&
      origin.userInfo.isEmpty) {
    final client = http.Client();
    ref.onDispose(client.close);
    return GeminiProxy(origin, client);
  }
  if (kDebugMode && const bool.fromEnvironment('NUBCAL_FIXTURE_AI')) {
    return const FixtureAi();
  }
  return const OfflineAi();
});
