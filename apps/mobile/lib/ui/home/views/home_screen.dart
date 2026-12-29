import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/calendar.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/dashed.dart';
import '../../core/widgets/wellness.dart';
import '../../meals/view_models/meal_editor_view_model.dart';
import '../../meals/views/meal_widgets.dart';
import '../view_models/home_view_model.dart';
import 'day_globe.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _pickDay(BuildContext context, WidgetRef ref) async {
    final state = ref.read(homeViewModelProvider);
    final day = await showDatePicker(
      context: context,
      initialDate: state.selectedDay,
      firstDate: DateTime(2020),
      lastDate: state.today,
    );
    if (day != null && context.mounted) {
      ref.read(homeViewModelProvider.notifier).selectDay(dayOnly(day));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);
    final meals = state.meals.value ?? const [];
    final logged = mealTypes
        .where((type) => meals.any((meal) => meal.type == type))
        .length;
    return WellnessScrollPage(
      heading: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WellnessHeading(
            'Welcome back',
            caption: state.isToday
                ? 'You’re on track to…'
                : 'Looking back at ${formatDay(state.selectedDay)}',
            trailing: HexButton(
              icon: Icons.auto_awesome_rounded,
              tooltip: 'AI Coach',
              onPressed: () => context.go('/coach'),
            ),
          ),
          Align(child: DayGlobe(state: state)),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _WeekSelector(
              today: state.today,
              selected: state.selectedDay,
              loggedDays: state.loggedDays,
              onChanged: ref.read(homeViewModelProvider.notifier).selectDay,
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${state.isToday ? 'Today, ' : ''}'
                    '${formatDay(state.selectedDay)}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$logged/${mealTypes.length} • '
                    '${formatNumber(context, state.totalKcal ?? 0)} kcal '
                    'logged',
                    style: const TextStyle(color: slate, fontSize: 15),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _pickDay(context, ref),
              tooltip: 'Choose a day',
              icon: const Icon(Icons.calendar_month_rounded, size: 22),
              style: IconButton.styleFrom(
                backgroundColor: fog,
                foregroundColor: ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        MealDay(day: state.selectedDay, meals: state.meals),
      ],
    );
  }
}

/// The last seven days. A dashed circle marks a day without a meal.
class _WeekSelector extends StatelessWidget {
  const _WeekSelector({
    required this.today,
    required this.selected,
    required this.loggedDays,
    required this.onChanged,
  });

  final DateTime today;
  final DateTime selected;
  final Set<String> loggedDays;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final locales = MaterialLocalizations.of(context);
    return Row(
      children: [
        for (final day in weekEnding(today))
          Expanded(
            child: Semantics(
              label: locales.formatFullDate(day),
              value: loggedDays.contains(dayKey(day))
                  ? 'Meals logged'
                  : 'No meals',
              selected: selected == day,
              button: true,
              onTap: () => onChanged(day),
              child: ExcludeSemantics(
                child: InkResponse(
                  radius: 24,
                  onTap: () => onChanged(day),
                  child: SizedBox(
                    height: 48,
                    child: Center(child: _dot(day, locales)),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _dot(DateTime day, MaterialLocalizations locales) {
    final isSelected = selected == day;
    final letter = Padding(
      padding: const EdgeInsets.all(5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          locales.narrowWeekdays[day.weekday % 7],
          style: TextStyle(
            fontFamily: serif,
            fontSize: 13,
            color: isSelected ? ink : Colors.white,
          ),
        ),
      ),
    );
    if (!isSelected && !loggedDays.contains(dayKey(day))) {
      return DashedCircle(
        size: 28,
        color: const Color(0xB3FFFFFF),
        child: letter,
      );
    }
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? Colors.white : const Color(0x52FFFFFF),
      ),
      child: letter,
    );
  }
}
