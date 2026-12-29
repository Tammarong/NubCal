import '../models/steps.dart';

abstract interface class StepsRepository {
  Future<Map<String, StepCount>> stepsFor(List<DateTime> dates);
  Future<Map<String, StepCount>> stepHistory();
  Future<void> saveSteps(Map<String, StepCount> newSteps);
}
