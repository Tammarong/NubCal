import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../di/dependencies.dart';
import '../domain/models/calendar.dart';
import '../domain/models/game.dart';
import '../domain/use_cases/game_rules.dart';
import '../ui/core/state/app_data.dart';
import '../ui/core/widgets/wellness.dart';
import '../ui/home/view_models/home_view_model.dart';
import '../ui/meals/meal_start.dart';
import '../ui/profile/views/welcome_flow.dart';
import '../ui/progress/views/celebration.dart';
import 'tab_bar.dart';

/// The Coach's place among the shell's branches. It has no tab of its own.
const coachBranch = 4;

/// Holds the tabs, first-run setup and app-wide events.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.nav, super.key});

  final StatefulNavigationShell nav;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(todayProvider.notifier).refresh(),
  );
  bool _checkedRecovery = false;
  GameProgress? _celebrated;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _maybeRecoverPhoto() {
    if (_checkedRecovery) return;
    _checkedRecovery = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_recoverPhoto());
    });
  }

  Future<void> _recoverPhoto() async {
    try {
      final photo = await ref.read(mealPhotoSourceProvider).recoverLostPhoto();
      if (!mounted || photo == null) return;
      unawaited(
        context.push(
          '/meals/new',
          extra: MealStart(day: dayOnly(DateTime.now()), photo: photo),
        ),
      );
    } catch (_) {
      // The normal camera and gallery actions remain available.
    }
  }

  void _addMeal() {
    // On Home, add to the day being looked at.
    final day = widget.nav.currentIndex == 0
        ? ref.read(homeViewModelProvider).selectedDay
        : ref.read(todayProvider);
    unawaited(context.push('/meals/add', extra: MealStart(day: day)));
  }

  void _celebrate(AsyncValue<GameProgress> next) {
    final progress = next.value;
    if (progress == null || next.isLoading) return;
    final before = _celebrated;
    _celebrated = progress;
    // The first value is what the user already had when the app opened.
    if (before == null) return;
    final milestone = milestoneBetween(before, progress);
    if (milestone != null) showMilestone(context, milestone);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(gameProgressProvider, (_, next) => _celebrate(next));
    final profile = ref.watch(profileProvider);
    if (profile.value != null) _maybeRecoverPhoto();
    return profile.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(profileProvider),
            child: const Text('Retry loading NubCal'),
          ),
        ),
      ),
      data: (value) => value == null
          ? const Scaffold(body: WelcomeFlow())
          : PopScope(
              // The Coach opens from Home, so Back returns there.
              canPop: widget.nav.currentIndex != coachBranch,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) widget.nav.goBranch(0);
              },
              child: Scaffold(
                // Pages scroll behind the floating bar.
                extendBody: true,
                body: WellnessSafeArea(child: widget.nav),
                bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
                    ? null
                    : PillTabBar(
                        selected: widget.nav.currentIndex,
                        onSelected: widget.nav.goBranch,
                        onAdd: _addMeal,
                      ),
              ),
            ),
    );
  }
}
