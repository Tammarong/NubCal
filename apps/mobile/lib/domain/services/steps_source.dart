import '../models/steps.dart';

abstract interface class StepsSource {
  bool get usesFixtures;
  Future<WalkingAccess> access({required bool request});
  Future<Map<String, StepCount>> readDays(List<DateTime> days);
}
