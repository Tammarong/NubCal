import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/widgets/wellness.dart';
import '../meal_start.dart';
import '../view_models/meals_view_model.dart';
import 'meal_widgets.dart';

class MealsScreen extends ConsumerWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mealsViewModelProvider);
    final titles = Theme.of(context).textTheme;
    return WellnessScrollPage(
      heading: const WellnessHeading(
        'Meals',
        caption: 'Log what you eat and review your day.',
      ),
      children: [
        Text('Today, ${formatDay(state.today)}', style: titles.titleLarge),
        const SizedBox(height: 16),
        MealDay(day: state.today, meals: state.meals),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () =>
              context.push('/meals/add', extra: MealStart(day: state.today)),
          child: const Text('Add a Meal'),
        ),
        if (state.past.isNotEmpty) ...[
          const SizedBox(height: 28),
          Text('Past meals', style: titles.titleLarge),
          const SizedBox(height: 14),
          for (final meal in state.past)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MealTile(
                meal: meal,
                onTap: () => context.push('/meals/detail', extra: meal),
              ),
            ),
        ],
      ],
    );
  }
}
