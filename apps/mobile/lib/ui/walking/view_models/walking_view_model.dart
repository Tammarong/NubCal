import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/calendar.dart';
import '../../../domain/models/steps.dart';
import '../../core/state/app_data.dart';

typedef _Sync = ({WalkingAccess? access, bool isRefreshing, String? error});

/// Tracks the Health Connect request separately from the saved steps, so new
/// data never resets a request that is still running.
class _StepSync extends Notifier<_Sync> {
  @override
  _Sync build() => (access: null, isRefreshing: false, error: null);

  Future<void> refresh({required bool request}) async {
    if (state.isRefreshing) return;
    var access = state.access;
    String? error;
    state = (access: access, isRefreshing: true, error: null);
    try {
      access = await ref.read(stepsSourceProvider).access(request: request);
      if (!ref.mounted) return;
      state = (access: access, isRefreshing: true, error: null);
      if (access == WalkingAccess.allowed) {
        await ref.read(syncStepsProvider)(ref.read(todayProvider));
        if (!ref.mounted) return;
        ref
          ..invalidate(stepWeekProvider)
          ..invalidate(stepHistoryProvider);
      }
    } catch (_) {
      error = 'Could not refresh steps. Try again.';
    }
    if (ref.mounted) {
      state = (access: access, isRefreshing: false, error: error);
    }
  }
}

final _stepSyncProvider = NotifierProvider<_StepSync, _Sync>(_StepSync.new);

class WalkingState {
  const WalkingState({
    required this.today,
    required this.week,
    required this.target,
    required this.usesSampleSteps,
    required this.access,
    required this.isRefreshing,
    required this.error,
  });

  final DateTime today;
  final Map<String, StepCount> week;
  final int target;
  final bool usesSampleSteps;
  final WalkingAccess? access;
  final bool isRefreshing;
  final String? error;

  StepCount? get todaySteps => week[dayKey(today)];
}

class WalkingViewModel extends Notifier<WalkingState> {
  @override
  WalkingState build() {
    final sync = ref.watch(_stepSyncProvider);
    return WalkingState(
      today: ref.watch(todayProvider),
      week: ref.watch(stepWeekProvider).value ?? const {},
      target: ref.watch(profileProvider).value?.stepTarget ?? 0,
      usesSampleSteps: ref.watch(stepsSourceProvider).usesFixtures,
      access: sync.access,
      isRefreshing: sync.isRefreshing,
      error: sync.error,
    );
  }

  /// Reads new steps. Android only asks for permission when [request] is true.
  Future<void> refresh({required bool request}) =>
      ref.read(_stepSyncProvider.notifier).refresh(request: request);
}

final walkingViewModelProvider =
    NotifierProvider<WalkingViewModel, WalkingState>(WalkingViewModel.new);
