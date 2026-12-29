import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/calendar.dart';
import '../../../domain/models/game.dart';
import '../../../domain/models/meal.dart';
import '../../../domain/models/steps.dart';
import '../../core/state/app_data.dart';

class HomeState {
  const HomeState({
    required this.today,
    required this.selectedDay,
    required this.meals,
    required this.loggedDays,
    required this.steps,
    required this.stepTarget,
    required this.calorieTarget,
    required this.usesSampleSteps,
    required this.progress,
  });

  final DateTime today;
  final DateTime selectedDay;
  final AsyncValue<List<Meal>> meals;

  /// Days with at least one meal, by `dayKey`.
  final Set<String> loggedDays;
  final StepCount? steps;
  final int stepTarget;
  final int? calorieTarget;
  final bool usesSampleSteps;
  final GameProgress? progress;

  bool get isToday => selectedDay == today;

  int? get totalKcal =>
      meals.value?.fold<double>(0, (total, meal) => total + meal.kcal).round();
}

/// The day picked on Home, or null to follow today.
class _PickedDay extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void pick(DateTime? day) => state = day;
}

final _pickedDayProvider = NotifierProvider<_PickedDay, DateTime?>(
  _PickedDay.new,
);

class HomeViewModel extends Notifier<HomeState> {
  @override
  HomeState build() {
    final today = ref.watch(todayProvider);
    final day = ref.watch(_pickedDayProvider) ?? today;
    final profile = ref.watch(profileProvider).value;
    return HomeState(
      today: today,
      selectedDay: day,
      meals: ref.watch(mealsProvider(day)),
      loggedDays: {...?ref.watch(mealHistoryProvider).value?.keys},
      steps: ref.watch(stepWeekProvider).value?[dayKey(day)],
      stepTarget: profile?.stepTarget ?? 0,
      calorieTarget: profile?.calorieTarget,
      usesSampleSteps: ref.watch(stepsSourceProvider).usesFixtures,
      progress: ref.watch(gameProgressProvider).value,
    );
  }

  void selectDay(DateTime day) => ref
      .read(_pickedDayProvider.notifier)
      .pick(day == state.today ? null : day);
}

final homeViewModelProvider = NotifierProvider<HomeViewModel, HomeState>(
  HomeViewModel.new,
);
