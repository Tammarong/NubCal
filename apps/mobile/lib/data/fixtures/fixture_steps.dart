import '../../domain/models/calendar.dart';
import '../../domain/models/steps.dart';
import '../../domain/services/steps_source.dart';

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
