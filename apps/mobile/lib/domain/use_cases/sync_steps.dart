import '../models/calendar.dart';
import '../repositories/steps_repository.dart';
import '../services/steps_source.dart';

/// Copies the last seven days of steps from the device into the local log.
class SyncSteps {
  const SyncSteps(this._source, this._repository);

  final StepsSource _source;
  final StepsRepository _repository;

  Future<void> call(DateTime today) async {
    // Preview steps are kept out of a personal log.
    if (_source.usesFixtures) return;
    await _repository.saveSteps(await _source.readDays(weekEnding(today)));
  }
}
