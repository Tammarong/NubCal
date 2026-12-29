import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models/calendar.dart';
import '../domain/models/meal.dart';
import '../ui/coach/views/coach_screen.dart';
import '../ui/core/state/app_data.dart';
import '../ui/home/views/home_screen.dart';
import '../ui/meals/meal_start.dart';
import '../ui/meals/views/meal_detail_screen.dart';
import '../ui/meals/views/meal_editor.dart';
import '../ui/meals/views/meals_screen.dart';
import '../ui/meals/views/method_screen.dart';
import '../ui/profile/views/profile_screen.dart';
import '../ui/progress/views/progress_screen.dart';
import '../ui/walking/views/walking_screen.dart';
import 'app_shell.dart';

GoRouter createRouter() => GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, nav) => AppShell(nav: nav),
      branches: [
        _branch('/home', const HomeScreen()),
        _branch('/meals', const MealsScreen()),
        _branch('/walking', const WalkingScreen()),
        _branch('/profile', const ProfileScreen()),
        _branch('/coach', const CoachScreen()),
      ],
    ),
    GoRoute(
      path: '/progress',
      builder: (context, state) =>
          const _RequiresProfile(child: ProgressScreen()),
    ),
    GoRoute(
      path: '/meals/add',
      builder: (context, state) {
        final extra = state.extra;
        return _RequiresProfile(
          child: MethodScreen(
            day: extra is MealStart ? extra.day : dayOnly(DateTime.now()),
            type: extra is MealStart ? extra.type : null,
          ),
        );
      },
    ),
    GoRoute(
      path: '/meals/detail',
      // Android can restore the route without the meal it was opened with.
      redirect: (context, state) => state.extra is Meal ? null : '/meals',
      builder: (context, state) =>
          _RequiresProfile(child: MealDetailScreen(meal: state.extra! as Meal)),
    ),
    GoRoute(
      path: '/meals/new',
      builder: (context, state) {
        final extra = state.extra;
        return _RequiresProfile(
          child: MealEditor(
            start: extra is MealStart
                ? extra
                : MealStart(day: dayOnly(DateTime.now())),
          ),
        );
      },
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      builder: (context, state) => _RequiresProfile(child: screen),
    ),
  ],
);

class _RequiresProfile extends ConsumerWidget {
  const _RequiresProfile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(profileProvider).value == null
      ? const SizedBox.shrink()
      : child;
}
