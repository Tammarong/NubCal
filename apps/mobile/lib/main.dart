import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'application.dart';
import 'domain/models.dart';
import 'ui/coach_screen.dart';
import 'ui/dashboard.dart';
import 'ui/meals_screen.dart';
import 'ui/profile_screen.dart';
import 'ui/theme.dart';
import 'ui/walking_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: NubCalApp()));
}

class NubCalApp extends StatefulWidget {
  const NubCalApp({super.key});

  @override
  State<NubCalApp> createState() => _NubCalAppState();
}

class _NubCalAppState extends State<NubCalApp> {
  late final _router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, nav) => _AppShell(nav: nav),
        branches: [
          _branch('/home', (profile) => HomeScreen(profile: profile)),
          _branch('/meals', (profile) => const MealsScreen()),
          _branch('/walking', (profile) => WalkingScreen(profile: profile)),
          _branch('/coach', (profile) => CoachScreen(profile: profile)),
          _branch('/profile', (profile) => ProfileScreen(profile: profile)),
        ],
      ),
      GoRoute(
        path: '/meals/new',
        builder: (context, state) => _WithProfile(
          builder: (profile) {
            final extra = state.extra;
            return MealEditor(
              start: extra is MealStart
                  ? extra
                  : MealStart(
                      day: dayOnly(DateTime.now()),
                      scan: extra is XFile,
                    ),
              recovered: extra is XFile ? extra : null,
            );
          },
        ),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'NubCal',
    debugShowCheckedModeBanner: false,
    theme: nubCalTheme(),
    routerConfig: _router,
  );
}

StatefulShellBranch _branch(String path, Widget Function(Profile) builder) =>
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: path,
          builder: (context, state) => _WithProfile(builder: builder),
        ),
      ],
    );

class _WithProfile extends ConsumerWidget {
  const _WithProfile({required this.builder});

  final Widget Function(Profile) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    return profile == null ? const SizedBox.shrink() : builder(profile);
  }
}

class _AppShell extends ConsumerStatefulWidget {
  const _AppShell({required this.nav});

  final StatefulNavigationShell nav;

  @override
  ConsumerState<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<_AppShell> {
  bool _checkedRecovery = false;

  void _maybeRecoverPhoto() {
    if (_checkedRecovery || !Platform.isAndroid) return;
    _checkedRecovery = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_recoverPhoto());
    });
  }

  Future<void> _recoverPhoto() async {
    try {
      final response = await ImagePicker().retrieveLostData();
      final files = response.files;
      if (mounted && files != null && files.isNotEmpty) {
        unawaited(context.push('/meals/new', extra: files.first));
      }
    } catch (_) {
      // The normal camera and gallery actions remain available.
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    return profile
        .whenData((value) {
          if (value != null) _maybeRecoverPhoto();
          return value;
        })
        .when(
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
                  bottomNavigationBar:
                      MediaQuery.viewInsetsOf(context).bottom > 0
                      ? null
                      : SafeArea(
                          top: false,
                          minimum: const EdgeInsets.fromLTRB(10, 3, 10, 7),
                          child: ContentRail(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: const Color(0xFF494057),
                                ),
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
                                  selectedIndex: widget.nav.currentIndex,
                                  onDestinationSelected: widget.nav.goBranch,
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
                                      icon: Icon(
                                        Icons.chat_bubble_outline_rounded,
                                      ),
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
                        ),
                ),
        );
  }
}
