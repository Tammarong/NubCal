import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/calendar.dart';
import '../../../domain/models/steps.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../../meals/views/meal_widgets.dart';
import '../view_models/home_view_model.dart';
import 'energy_ring.dart';
import 'progress_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);
    final progress = state.progress;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _DashboardHero(
          today: state.today,
          selected: state.selectedDay,
          total: state.totalKcal,
          target: state.calorieTarget,
          calorieLoadError: state.meals.hasError,
          onDaySelected: ref.read(homeViewModelProvider.notifier).selectDay,
        ),
        WellnessPanel(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (progress != null) ...[
                  ProgressCard(progress: progress),
                  const SizedBox(height: 18),
                ],
                Text(
                  state.isToday ? 'Today’s meals' : 'Meals for this day',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 3),
                Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatFullDate(state.selectedDay),
                  style: const TextStyle(color: plum),
                ),
                const SizedBox(height: 14),
                MealActions(day: state.selectedDay),
                const SizedBox(height: 14),
                MealList(meals: state.meals),
                const SizedBox(height: 14),
                _StepsCard(
                  count: state.steps,
                  target: state.stepTarget,
                  sample: state.usesSampleSteps,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.go('/coach'),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Open AI Coach'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.today,
    required this.selected,
    required this.total,
    required this.target,
    required this.calorieLoadError,
    required this.onDaySelected,
  });

  final DateTime today;
  final DateTime selected;
  final int? total;
  final int? target;
  final bool calorieLoadError;
  final ValueChanged<DateTime> onDaySelected;

  String _targetStatus(BuildContext context, int target) {
    final remaining = total == null ? null : target - total!;
    if (remaining == null) {
      return 'Target: ${formatNumber(context, target)} kcal';
    }
    if (remaining == 0) return 'Daily target reached';
    final amount = formatNumber(context, remaining.abs());
    return remaining > 0
        ? '$amount kcal remaining'
        : '$amount kcal above target';
  }

  @override
  Widget build(BuildContext context) {
    final goal = target;
    final theme = Theme.of(context);
    return WellnessHero(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.spa_rounded, color: heroSecondary, size: 21),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'NubCal',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
                WellnessIconButton(
                  onPressed: () => context.go('/profile'),
                  tooltip: 'Open profile',
                  icon: Icons.person_outline_rounded,
                ),
              ],
            ),
            Text(
              'Welcome back',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Align(
              child: EnergyRing(total: total, target: goal),
            ),
            const SizedBox(height: 8),
            if (calorieLoadError)
              const Text(
                'Calories could not load',
                textAlign: TextAlign.center,
                style: TextStyle(color: heroSecondary),
              )
            else if (goal != null && goal > 0)
              Column(
                children: [
                  Text(
                    _targetStatus(context, goal),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Daily target ${formatNumber(context, goal)} kcal',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: heroSecondary),
                  ),
                ],
              )
            else
              Align(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => context.go('/profile'),
                  child: const Text('Set a calorie target'),
                ),
              ),
            const SizedBox(height: 12),
            _WeekSelector(
              today: today,
              selected: selected,
              onChanged: onDaySelected,
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekSelector extends StatelessWidget {
  const _WeekSelector({
    required this.today,
    required this.selected,
    required this.onChanged,
  });

  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final locales = MaterialLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = ((constraints.maxWidth - 7 * 48) / 6).clamp(2.0, 7.0);
        final width = ((constraints.maxWidth - 6 * gap) / 7).clamp(48.0, 72.0);
        return Align(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: [
                for (final (index, day) in weekEnding(today).indexed)
                  Padding(
                    padding: EdgeInsets.only(right: index == 6 ? 0 : gap),
                    child: Semantics(
                      label: locales.formatFullDate(day),
                      selected: selected == day,
                      button: true,
                      onTap: () => onChanged(day),
                      child: ExcludeSemantics(
                        child: Material(
                          color: selected == day
                              ? Colors.white
                              : const Color(0x26FFFFFF),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => onChanged(day),
                            child: ConstrainedBox(
                              constraints: BoxConstraints.tightFor(
                                width: width,
                              ).copyWith(minHeight: 54),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: DefaultTextStyle(
                                  style: TextStyle(
                                    color: selected == day
                                        ? nightDock
                                        : Colors.white,
                                    fontSize: 12,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        locales.narrowWeekdays[day.weekday % 7],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${day.day}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard({
    required this.count,
    required this.target,
    required this.sample,
  });

  final StepCount? count;
  final int target;
  final bool sample;

  @override
  Widget build(BuildContext context) {
    final steps = count?.steps;
    final value = steps == null
        ? 'No step data'
        : '${formatNumber(context, steps)} of ${formatNumber(context, target)} steps';
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const TraitIcon(
                Icons.directions_walk_rounded,
                background: softLeaf,
                foreground: leaf,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sample ? 'Sample steps' : 'Steps',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(value, style: const TextStyle(color: plum)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Open Walking',
                onPressed: () => context.go('/walking'),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ],
          ),
          if (steps != null && target > 0) ...[
            const SizedBox(height: 9),
            LinearProgressIndicator(
              value: (steps / target).clamp(0.0, 1.0),
              minHeight: 7,
              borderRadius: BorderRadius.circular(6),
              color: leaf,
              backgroundColor: softLeaf,
              semanticsLabel: value,
            ),
          ],
        ],
      ),
    );
  }
}
