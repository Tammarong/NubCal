import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application.dart';
import '../domain/models.dart';
import 'theme.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({required this.profile, super.key});

  final Profile profile;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    final day = _selected ?? today;
    final key = dayKey(day);
    final meals = ref.watch(mealsProvider(key));
    final steps = ref
        .watch(stepHistoryProvider(dayKey(today)))
        .asData
        ?.value[key];
    final sampleSteps = ref.watch(stepsSourceProvider).usesFixtures;
    final total = meals.asData?.value
        .fold<double>(0, (sum, meal) => sum + meal.kcal)
        .round();
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(day);
    final profile = widget.profile;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _DashboardHero(
          today: today,
          selected: day,
          total: total,
          target: profile.calorieTarget,
          calorieLoadError: meals.hasError,
          onDaySelected: (date) =>
              setState(() => _selected = date == today ? null : date),
        ),
        WellnessPanel(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  day == today ? 'Today’s meals' : 'Meals for this day',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 3),
                Text(dateLabel, style: const TextStyle(color: plum)),
                const SizedBox(height: 14),
                MealActions(day: day),
                const SizedBox(height: 14),
                MealList(meals: meals),
                const SizedBox(height: 14),
                _StepsCard(
                  count: steps,
                  target: profile.stepTarget,
                  sample: sampleSteps,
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
              child: _EnergyOrb(total: total, target: goal),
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

class _EnergyOrb extends StatelessWidget {
  const _EnergyOrb({required this.total, required this.target});

  final int? total;
  final int? target;

  @override
  Widget build(BuildContext context) {
    final number = total;
    final goal = target;
    final ratio = number == null || goal == null || goal <= 0
        ? 0.0
        : (number / goal).clamp(0.0, 1.0);
    final value = number == null ? '—' : formatNumber(context, number);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 420);

    return Semantics(
      label: number == null
          ? 'Calorie total unavailable'
          : '$value kilocalories logged',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 174,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0x3CB7ADFF), Color(0x125FDAFF), Color(0x35BCBEFF)],
              stops: [0, .70, 1],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x36ADAAFF),
                blurRadius: 26,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: ratio),
                duration: duration,
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => CircularProgressIndicator(
                  value: progress,
                  color: const Color(0xFFD9CBFF),
                  backgroundColor: const Color(0x58E7E4FF),
                  strokeCap: StrokeCap.round,
                  strokeWidth: 4,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 22,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.local_fire_department_outlined,
                      color: heroSecondary,
                      size: 23,
                    ),
                    const SizedBox(height: 3),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontSize: 43,
                                height: 1.02,
                              ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'kcal logged',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: heroSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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

String formatNumber(BuildContext context, int number) =>
    MaterialLocalizations.of(context).formatDecimal(number);

class MealStart {
  const MealStart({required this.day, this.scan = false});

  final DateTime day;
  final bool scan;
}
