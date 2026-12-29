import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/globe.dart';
import '../../progress/views/plant_scene.dart';
import '../../progress/views/progress_labels.dart';
import '../view_models/home_view_model.dart';

/// The day at a glance. Swipe between calories, steps and the 3D plant; the
/// rim shows how far along the visible one is.
class DayGlobe extends StatefulWidget {
  const DayGlobe({required this.state, super.key});

  final HomeState state;

  @override
  State<DayGlobe> createState() => _DayGlobeState();
}

class _DayGlobeState extends State<DayGlobe> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next(int count) {
    final page = (_page + 1) % count;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  static double _ratio(int? value, int? target) =>
      value == null || target == null || target <= 0 ? 0 : value / target;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final progress = state.progress;
    final ratios = [
      _ratio(state.totalKcal, state.calorieTarget),
      _ratio(state.steps?.steps, state.stepTarget),
      progress?.levelFraction ?? 0,
    ];
    return Globe(
      ratio: ratios[_page],
      child: Stack(
        children: [
          PageView(
            controller: _pages,
            onPageChanged: (page) => setState(() => _page = page),
            children: [_calories(context), _steps(context), _level(context)],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Semantics(
              button: true,
              label: 'Page ${_page + 1} of ${ratios.length}, show next',
              excludeSemantics: true,
              onTap: () => _next(ratios.length),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _next(ratios.length),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < ratios.length; index++)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index == _page
                                ? Colors.white
                                : const Color(0x66FFFFFF),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calories(BuildContext context) {
    final state = widget.state;
    final total = state.totalKcal;
    final target = state.calorieTarget;
    final hasTarget = target != null && target > 0;
    final remaining = hasTarget && total != null ? target - total : null;
    String kcal(int value) => formatNumber(context, value);
    return _GlobePage(
      mark: const AppleMark(size: 26),
      headline: state.meals.hasError
          ? 'Calories could\nnot load'
          : !hasTarget
          ? 'Set a calorie\ntarget'
          : switch (remaining) {
              null => 'Calories\ntoday',
              0 => 'Daily target\nreached',
              > 0 => '${kcal(remaining)} kcal\nremaining',
              _ => '${kcal(-remaining)} kcal\nabove target',
            },
      value: total,
      caption: hasTarget ? 'of ${kcal(target)} kcal' : 'kcal logged',
      semantics: total == null
          ? 'Calorie total unavailable'
          : '${kcal(total)} kilocalories logged',
      onTap: () => context.go(hasTarget ? '/meals' : '/profile'),
    );
  }

  Widget _steps(BuildContext context) {
    final state = widget.state;
    final steps = state.steps?.steps;
    final target = formatNumber(context, state.stepTarget);
    return _GlobePage(
      mark: const Icon(
        Icons.directions_walk_rounded,
        color: Colors.white,
        size: 26,
      ),
      headline: state.usesSampleSteps
          ? 'Sample steps\nfor this preview'
          : steps == null
          ? 'No step data\nfor this day'
          : 'Steps you\ntook',
      value: steps,
      caption: 'of $target steps',
      semantics: steps == null
          ? 'No step data'
          : '${formatNumber(context, steps)} of $target steps',
      onTap: () => context.go('/walking'),
    );
  }

  Widget _level(BuildContext context) {
    final progress = widget.state.progress;
    if (progress == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      hint: 'Opens your progress',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/progress'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(36, 14, 36, 46),
          child: Column(
            children: [
              Expanded(
                child: IgnorePointer(child: PlantScene(progress: progress)),
              ),
              _FitText(
                'Level ${progress.level} · ${progress.stage.label}',
                style: serifText.copyWith(color: Colors.white, fontSize: 18),
              ),
              _FitText(
                streakLabel(progress),
                style: const TextStyle(color: skyText, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlobePage extends StatelessWidget {
  const _GlobePage({
    required this.mark,
    required this.headline,
    required this.value,
    required this.caption,
    required this.semantics,
    required this.onTap,
  });

  final Widget mark;
  final String headline;
  final int? value;
  final String caption;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final number = Theme.of(
      context,
    ).textTheme.headlineLarge?.copyWith(color: Colors.white);
    final count = value;
    return Semantics(
      button: true,
      label: '$semantics. ${headline.replaceAll('\n', ' ')}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 26, 40, 48),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                mark,
                const SizedBox(height: 8),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: serifText.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                if (count == null)
                  Text('—', style: number)
                else
                  CountUp(
                    value: count,
                    format: (value) => formatNumber(context, value),
                    style: number,
                  ),
                const SizedBox(height: 6),
                Text(
                  caption,
                  style: const TextStyle(color: skyText, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FitText extends StatelessWidget {
  const _FitText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, style: style),
  );
}
