import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/meal.dart';
import '../../core/format.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/globe.dart';
import '../../core/widgets/wellness.dart';
import 'meal_widgets.dart';

class MealDetailScreen extends ConsumerWidget {
  const MealDetailScreen({required this.meal, super.key});

  final Meal meal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(profileProvider).value?.calorieTarget;
    final share = target == null || target <= 0
        ? null
        : (meal.kcal / target * 100).round();
    final time = meal.loggedAt;
    final day = meal.day;
    String two(int number) => '${number % 100}'.padLeft(2, '0');
    return Scaffold(
      backgroundColor: fog,
      appBar: AppBar(
        title: Text('${meal.type} Details'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${time == null ? '' : '${formatTime(time)}\n'}'
                '${two(day.day)}.${two(day.month)}.${two(day.year)}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 14, height: 1.35),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentRail(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _DetailCard(
                title: 'Energy',
                caption: 'kcal in this meal',
                trailing: _RoundAction(
                  icon: Icons.info_rounded,
                  tooltip: 'How this is calculated',
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('How this is calculated'),
                      content: const Text(
                        'For each food: portion in grams × calories per '
                        '100 g ÷ 100. The meal is the sum of its foods.',
                        style: serifText,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 28),
                    EnergyOrb(kcal: meal.kcal.round()),
                    const SizedBox(height: 32),
                    Text(
                      share == null
                          ? 'Set a calorie target in Profile to see how this '
                                'meal fits your day.'
                          : 'That is about $share% of your '
                                '${formatNumber(context, target!)} kcal '
                                'daily target.',
                      textAlign: TextAlign.center,
                      style: serifText.copyWith(fontSize: 16),
                    ),
                  ],
                ),
              ),
              _DetailCard(
                title: 'Meal',
                caption: foodNames(meal),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    for (final portion in meal.portions)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                portion.name,
                                style: serifText.copyWith(fontSize: 16),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Align(
                                alignment: Alignment.topRight,
                                heightFactor: 1,
                                child: Text(
                                  textAlign: TextAlign.right,
                                  '${formatNumber(context, portion.grams.round())} g'
                                  ' • '
                                  '${formatNumber(context, portion.kcal.round())} '
                                  'kcal',
                                  style: const TextStyle(color: slate),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              _DetailCard(
                title: 'Energy by food',
                child: _FoodBars(meal: meal),
              ),
              _DetailCard(
                title: 'Meal totals',
                child: Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (value, label) in [
                        ('${meal.portions.length}', 'Foods'),
                        (
                          '${formatNumber(context, meal.grams.round())} g',
                          'Weight',
                        ),
                        (formatNumber(context, meal.kcal.round()), 'Calories'),
                        (share == null ? '—' : '$share%', 'Of target'),
                      ])
                        Expanded(
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  value,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  label,
                                  style: const TextStyle(color: slate),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.child,
    this.caption,
    this.trailing,
  });

  final String title;
  final String? caption;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SurfaceCard(
      color: Colors.white,
      radius: 18,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    if (caption != null)
                      Text(
                        caption!,
                        style: const TextStyle(color: slate, fontSize: 15),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          child,
        ],
      ),
    ),
  );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: Icon(icon, color: const Color(0xFF5E93C4)),
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(backgroundColor: fog),
  );
}

/// The soft glowing ball behind a meal's calories.
class EnergyOrb extends StatelessWidget {
  const EnergyOrb({required this.kcal, super.key});

  final int kcal;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${formatNumber(context, kcal)} kilocalories',
    excludeSemantics: true,
    child: Container(
      width: 200,
      height: 200,
      padding: const EdgeInsets.all(28),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color(0xFF6B4EFF),
            Color(0xFF6E8CF8),
            Color(0xFFA0BFF6),
            Color(0xFFDCEAFA),
          ],
          stops: [0, .38, .72, 1],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x66E3CDF8), blurRadius: 44, spreadRadius: 6),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: CountUp(
          value: kcal,
          format: (value) => formatNumber(context, value),
          style: Theme.of(
            context,
          ).textTheme.headlineLarge?.copyWith(color: Colors.white),
        ),
      ),
    ),
  );
}

/// Each food's share of the meal, as colored blocks.
class _FoodBars extends StatelessWidget {
  const _FoodBars({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 5.0;
      final columns = meal.portions.length.clamp(2, 4);
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Wrap(
          spacing: gap,
          runSpacing: 12,
          children: [
            for (final (index, portion) in meal.portions.indexed)
              MergeSemantics(
                child: SizedBox(
                  width: width,
                  child: _bar(
                    context,
                    portion,
                    rainbow[index % rainbow.length],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _bar(BuildContext context, Portion portion, Color color) {
    final share = meal.kcal <= 0 ? 0.0 : portion.kcal / meal.kcal;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ColoredBox(
            color: fog,
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: share),
                  duration: motion(context, 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => FractionallySizedBox(
                    heightFactor: value,
                    widthFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          portion.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(color: slate, fontSize: 13, height: 1.2),
        ),
        Text(
          '${(share * 100).round()}%',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
