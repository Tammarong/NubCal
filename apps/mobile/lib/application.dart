import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'data/ai.dart';
import 'data/local_repository.dart';
import 'data/walking.dart';
import 'domain/models.dart';
import 'domain/ports.dart';

final repositoryProvider = Provider<NubCalRepository>((ref) {
  final repository = SqliteRepository();
  ref.onDispose(() => unawaited(repository.close()));
  return repository;
});

final profileProvider = FutureProvider<Profile?>(
  (ref) => ref.watch(repositoryProvider).loadProfile(),
);

final mealsProvider = FutureProvider.family<List<Meal>, String>(
  (ref, day) => ref.watch(repositoryProvider).mealsFor(DateTime.parse(day)),
);

final catalogProvider = FutureProvider<List<Food>>(
  (ref) => ref.watch(repositoryProvider).foods(),
);

final stepHistoryProvider =
    FutureProvider.family<Map<String, StepCount>, String>((ref, day) {
      final dates = weekEnding(DateTime.parse(day));
      final source = ref.watch(stepsSourceProvider);
      return source.usesFixtures
          ? source.readDays(dates)
          : ref.watch(repositoryProvider).stepsFor(dates);
    });

final stepsSourceProvider = Provider<StepsSource>((ref) {
  if (kDebugMode && const bool.fromEnvironment('NUBCAL_FIXTURE_STEPS')) {
    return const FixtureSteps();
  }
  return const HealthConnect();
});

final aiProvider = Provider<NubCalAi>((ref) {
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
  return const _OfflineAi();
});

class _OfflineAi implements NubCalAi {
  const _OfflineAi();

  @override
  bool get usesFixtures => false;

  @override
  Future<List<FoodEstimate>> scan(Uint8List image) async =>
      throw const AiUnavailable();

  @override
  Future<String> coach(List<ChatTurn> turns) async =>
      throw const AiUnavailable();
}
