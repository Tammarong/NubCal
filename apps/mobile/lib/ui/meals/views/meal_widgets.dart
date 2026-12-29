import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/meal.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/dashed.dart';
import '../../core/widgets/wellness.dart';
import '../meal_start.dart';
import '../view_models/meal_editor_view_model.dart';

String foodNames(Meal meal) =>
    meal.portions.map((item) => item.name).join(' • ');

/// A day's meals beside a timeline. Each kind of meal not logged yet keeps an
/// empty slot that adds it.
class MealDay extends StatelessWidget {
  const MealDay({required this.day, required this.meals, super.key});

  final DateTime day;
  final AsyncValue<List<Meal>> meals;

  @override
  Widget build(BuildContext context) => meals.when(
    loading: () => const LinearProgressIndicator(),
    error: (error, stack) =>
        const SurfaceCard(child: Text('Could not load meals.')),
    data: (entries) => Column(
      children: [
        for (final type in {
          ...mealTypes,
          for (final meal in entries) meal.type,
        })
          if (!entries.any((meal) => meal.type == type))
            _TimelineRow(
              child: _EmptySlot(day: day, type: type),
            )
          else
            // The newest meal comes first, but a day reads from the top down.
            for (final meal in entries.reversed)
              if (meal.type == type)
                _TimelineRow(
                  time: meal.loggedAt,
                  child: MealTile(
                    meal: meal,
                    logged: true,
                    onTap: () => context.push('/meals/detail', extra: meal),
                  ),
                ),
      ],
    ),
  );
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.child, this.time});

  final Widget child;
  final DateTime? time;

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: SizedBox(width: 2, child: ColoredBox(color: hairline)),
    );
    final at = time;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: child,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Column(
              children: [
                line,
                const SizedBox(height: 5),
                if (at == null)
                  Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: hairline, width: 2),
                    ),
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatTime(at),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                const SizedBox(height: 5),
                line,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.day, required this.type});

  final DateTime day;
  final String type;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    hint: 'Adds a meal',
    child: SurfaceCard(
      padding: const EdgeInsets.fromLTRB(24, 16, 22, 16),
      onTap: () => context.push(
        '/meals/add',
        extra: MealStart(day: day, type: type),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(type, style: Theme.of(context).textTheme.titleMedium),
          ),
          const DashedCircle(
            size: 32,
            color: Color(0xFFA9B4BC),
            child: Icon(Icons.add_rounded, size: 16, color: slate),
          ),
        ],
      ),
    ),
  );
}

class MealTile extends StatelessWidget {
  const MealTile({
    required this.meal,
    required this.onTap,
    this.logged = false,
    super.key,
  });

  final Meal meal;
  final VoidCallback onTap;

  /// Shows the check mark of a finished slot.
  final bool logged;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.fromLTRB(24, 16, 22, 16),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${meal.type}  '
                '(${formatNumber(context, meal.kcal.round())} kcal)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              logged ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
              color: logged ? ink : slate,
              size: 24,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          foodNames(meal),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: slate, fontSize: 15),
        ),
      ],
    ),
  );
}
