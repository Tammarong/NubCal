import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/meal.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/globe.dart';
import '../../core/widgets/wellness.dart';
import '../meal_start.dart';
import 'meal_widgets.dart';

/// Asks how to add a meal, then opens the editor in its place.
class MethodScreen extends ConsumerWidget {
  const MethodScreen({required this.day, this.type, super.key});

  final DateTime day;
  final String? type;

  void _open(BuildContext context, MealStart start) =>
      context.pushReplacement('/meals/new', extra: start);

  Future<void> _pickPastMeal(BuildContext context, WidgetRef ref) async {
    List<Meal> meals;
    try {
      meals = await ref.read(recentMealsProvider.future);
    } catch (_) {
      meals = const [];
    }
    if (!context.mounted) return;
    final meal = await showModalBottomSheet<Meal>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _PastMeals(meals: meals),
    );
    if (meal == null || !context.mounted) return;
    _open(context, MealStart(day: day, type: type, copyOf: meal));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choices = <(String, VoidCallback)>[
      for (final (label, method) in const [
        ('Add Food via Photo', MealMethod.camera),
        ('Import Image', MealMethod.gallery),
        ('Text Only', MealMethod.text),
      ])
        (
          label,
          () => _open(context, MealStart(day: day, type: type, method: method)),
        ),
      ('From Past Meals', () => unawaited(_pickPastMeal(context, ref))),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar.copyWith(systemNavigationBarColor: skyEnd),
      child: Material(
        child: Ink(
          decoration: const BoxDecoration(gradient: fullSkyGradient),
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                    child: Column(
                      children: [
                        Text(
                          'Select a Method',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: Colors.white, fontSize: 22),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Add your meal in the most convenient way',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: skyText, fontSize: 16),
                        ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        for (final (index, (label, onPressed))
                            in choices.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _Appear(
                              index: index,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 56),
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: Colors.white,
                                    width: 1.2,
                                  ),
                                  textStyle: serifText.copyWith(fontSize: 18),
                                ),
                                onPressed: onPressed,
                                child: Text(label),
                              ),
                            ),
                          ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        const _Cancel(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades the choices in one after another.
class _Appear extends StatelessWidget {
  const _Appear({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 350 + index * 110;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion(context, total),
      curve: Interval(index * 110 / total, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _Cancel extends StatelessWidget {
  const _Cancel();

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.pop(),
      child: const SizedBox.square(
        dimension: 64,
        child: Padding(
          padding: EdgeInsets.all(8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.close_rounded, color: ink, size: 24),
                Text(
                  'Cancel',
                  style: TextStyle(
                    color: ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PastMeals extends StatelessWidget {
  const _PastMeals({required this.meals});

  final List<Meal> meals;

  @override
  Widget build(BuildContext context) => ContentRail(
    child: ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text('From Past Meals', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        if (meals.isEmpty)
          const Text(
            'Meals you log will appear here, ready to log again.',
            style: TextStyle(color: slate),
          ),
        for (final meal in meals)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MealTile(
              meal: meal,
              onTap: () => Navigator.pop(context, meal),
            ),
          ),
      ],
    ),
  );
}
