import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../domain/ports.dart';

class HealthConnect implements StepsSource {
  const HealthConnect();

  static const _channel = MethodChannel('app.nubcal/walking');

  @override
  bool get usesFixtures => false;

  @override
  Future<WalkingAccess> access({required bool request}) async {
    try {
      final response = await _channel.invokeMethod<String>(
        request ? 'requestAccess' : 'checkAccess',
      );
      return switch (response) {
        'allowed' => WalkingAccess.allowed,
        'denied' => WalkingAccess.denied,
        _ => WalkingAccess.unavailable,
      };
    } on MissingPluginException {
      return WalkingAccess.unavailable;
    } on PlatformException {
      return WalkingAccess.unavailable;
    }
  }

  @override
  Future<Map<String, StepCount>> readDays(List<DateTime> days) async {
    final result = <String, StepCount>{};
    final now = DateTime.now();
    for (final date in days) {
      final day = dayOnly(date);
      if (!day.isBefore(now)) continue;
      final tomorrow = addDays(day, 1);
      final response = await _channel.invokeMapMethod<String, num>('readDay', {
        'start': day.millisecondsSinceEpoch,
        'end': (tomorrow.isBefore(now) ? tomorrow : now).millisecondsSinceEpoch,
      });
      final steps = response?['steps'];
      if (steps != null) {
        result[dayKey(day)] = StepCount(
          steps.toInt(),
          distanceMeters: response?['meters']?.toDouble(),
        );
      }
    }
    return result;
  }
}

class FixtureSteps implements StepsSource {
  const FixtureSteps();

  @override
  bool get usesFixtures => true;

  @override
  Future<WalkingAccess> access({required bool request}) async =>
      WalkingAccess.allowed;

  @override
  Future<Map<String, StepCount>> readDays(List<DateTime> days) async {
    const counts = [3800, 5600, 4150, 7020, 5300, 6800, 6428];
    return {
      for (final (index, day) in days.indexed)
        dayKey(day): StepCount(counts[index % counts.length]),
    };
  }
}
