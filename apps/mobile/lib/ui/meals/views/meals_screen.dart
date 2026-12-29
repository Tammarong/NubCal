import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/wellness.dart';
import '../view_models/meals_view_model.dart';
import 'meal_widgets.dart';

class MealsScreen extends ConsumerWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mealsViewModelProvider);
    return WellnessScrollPage(
      heading: const WellnessHeading(
        'Meals',
        caption: 'Log what you eat and review today’s calories.',
        icon: Icons.restaurant_outlined,
      ),
      children: [
        MealActions(day: state.today),
        const SizedBox(height: 20),
        Text('Today’s meals', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        MealList(meals: state.meals),
      ],
    );
  }
}
