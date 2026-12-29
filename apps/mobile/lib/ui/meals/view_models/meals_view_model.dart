import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/meal.dart';
import '../../core/state/app_data.dart';

typedef MealsState = ({
  DateTime today,
  AsyncValue<List<Meal>> meals,

  /// The latest different meals from before today.
  List<Meal> past,
});

class MealsViewModel extends Notifier<MealsState> {
  @override
  MealsState build() {
    final today = ref.watch(todayProvider);
    return (
      today: today,
      meals: ref.watch(mealsProvider(today)),
      past: [
        for (final meal in ref.watch(recentMealsProvider).value ?? <Meal>[])
          if (meal.day != today) meal,
      ],
    );
  }
}

final mealsViewModelProvider = NotifierProvider<MealsViewModel, MealsState>(
  MealsViewModel.new,
);
