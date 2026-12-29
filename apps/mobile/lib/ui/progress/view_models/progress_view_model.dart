import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/game.dart';
import '../../core/state/app_data.dart';
import '../../walking/view_models/walking_view_model.dart';

typedef ProgressState = ({
  AsyncValue<GameProgress> progress,
  bool usesSampleSteps,
});

class ProgressViewModel extends Notifier<ProgressState> {
  @override
  ProgressState build() => (
    progress: ref.watch(gameProgressProvider),
    usesSampleSteps: ref.watch(stepsSourceProvider).usesFixtures,
  );

  /// Counts recent steps if the user already allows it. Never asks.
  Future<void> syncSteps() =>
      ref.read(walkingViewModelProvider.notifier).refresh(request: false);

  void retry() => ref
    ..invalidate(mealHistoryProvider)
    ..invalidate(stepHistoryProvider)
    ..invalidate(gameProgressProvider);
}

final progressViewModelProvider =
    NotifierProvider<ProgressViewModel, ProgressState>(ProgressViewModel.new);
