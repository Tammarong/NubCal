import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/meal.dart';
import '../../core/state/app_data.dart';

typedef MealsState = ({DateTime today, AsyncValue<List<Meal>> meals});

class MealsViewModel extends Notifier<MealsState> {
  @override
  MealsState build() {
    final today = ref.watch(todayProvider);
    return (today: today, meals: ref.watch(mealsProvider(today)));
  }
}

final mealsViewModelProvider = NotifierProvider<MealsViewModel, MealsState>(
  MealsViewModel.new,
);
