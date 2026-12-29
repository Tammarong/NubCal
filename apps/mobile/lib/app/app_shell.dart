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
import '../ui/meals/meal_start.dart';
import '../ui/profile/views/profile_screen.dart';
import '../ui/progress/views/celebration.dart';

/// Holds the five tabs, first-run setup and app-wide events.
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
          extra: MealStart(
            day: dayOnly(DateTime.now()),
            scan: true,
            photo: photo,
          ),
        ),
      );
    } catch (_) {
      // The normal camera and gallery actions remain available.
    }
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
          ? const Scaffold(
              body: WellnessSafeArea(
                protectBottom: true,
                child: ProfileScreen(),
              ),
            )
          : Scaffold(
              body: WellnessSafeArea(child: widget.nav),
              bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
                  ? null
                  : _TabBar(nav: widget.nav),
            ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.nav});

  final StatefulNavigationShell nav;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(10, 3, 10, 7),
    child: ContentRail(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF494057)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1435215B),
              blurRadius: 18,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: NavigationBar(
            selectedIndex: nav.currentIndex,
            onDestinationSelected: nav.goBranch,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.restaurant_outlined),
                label: 'Meals',
              ),
              NavigationDestination(
                icon: Icon(Icons.directions_walk_rounded),
                label: 'Walking',
              ),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline_rounded),
                label: 'AI Coach',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
