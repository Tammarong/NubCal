import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/meal.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../meal_start.dart';

class MealActions extends StatelessWidget {
  const MealActions({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final scan = FilledButton.icon(
      onPressed: () =>
          context.push('/meals/new', extra: MealStart(day: day, scan: true)),
      icon: const Icon(Icons.center_focus_weak_rounded, size: 19),
      label: const Text('Scan meal'),
    );
    final manual = OutlinedButton.icon(
      onPressed: () => context.push('/meals/new', extra: MealStart(day: day)),
      icon: const Icon(Icons.add_rounded, size: 19),
      label: const Text('Add manually'),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
        if (constraints.maxWidth < 310 || largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [scan, const SizedBox(height: 8), manual],
          );
        }
        return Row(
          children: [
            Expanded(child: scan),
            const SizedBox(width: 8),
            Expanded(child: manual),
          ],
        );
      },
    );
  }
}

class MealList extends StatelessWidget {
  const MealList({required this.meals, super.key});

  final AsyncValue<List<Meal>> meals;

  @override
  Widget build(BuildContext context) => meals.when(
    loading: () => const LinearProgressIndicator(),
    error: (error, stack) =>
        const SurfaceCard(child: Text('Could not load meals.')),
    data: (entries) => entries.isEmpty
        ? const SurfaceCard(
            child: Text(
              'No meals logged for this date.',
              style: TextStyle(color: plum),
            ),
          )
        : Column(
            children: [
              for (final meal in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const TraitIcon(Icons.restaurant_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                meal.type,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                meal.portions
                                    .map((item) => item.name)
                                    .join(', '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: plum),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${formatNumber(context, meal.kcal.round())} kcal',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );
}
