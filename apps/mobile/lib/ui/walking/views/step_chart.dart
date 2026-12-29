import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/calendar.dart';
import '../../../domain/models/steps.dart';
import '../../core/format.dart';
import '../../core/scene3d/models.dart';
import '../../core/scene3d/scene_painter.dart';
import '../../core/scene3d/scene_view.dart';
import '../../core/theme/theme.dart';

/// A week of steps as 3D columns. Days that met the goal get a gold cap.
class StepChart extends StatelessWidget {
  const StepChart({
    required this.days,
    required this.steps,
    required this.target,
    super.key,
  });

  final List<DateTime> days;
  final Map<String, StepCount> steps;
  final int target;

  static const _height = 128.0;
  static const _tallestBar = 88.0;

  @override
  Widget build(BuildContext context) {
    final locales = MaterialLocalizations.of(context);
    final highest = steps.values.fold(
      math.max(1, target),
      (value, day) => math.max(value, day.steps),
    );
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 700);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final day in days)
              Expanded(
                child: _column(context, locales, day, highest, duration),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: _gold,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Gold top: daily goal reached',
                style: TextStyle(color: slate, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static const _gold = Color(0xFFFFCB45);

  Widget _column(
    BuildContext context,
    MaterialLocalizations locales,
    DateTime day,
    int highest,
    Duration duration,
  ) {
    final count = steps[dayKey(day)]?.steps;
    final reached = count != null && target > 0 && count >= target;
    final summary = count == null
        ? 'No data'
        : '${formatNumber(context, count)} steps'
              '${reached ? ', goal reached' : ''}';
    return Tooltip(
      message: '${locales.formatShortDate(day)} · $summary',
      child: Column(
        children: [
          SizedBox(
            height: _height,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (count ?? 0) / highest),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, fraction, _) => LayoutBuilder(
                builder: (context, constraints) => SceneView(
                  draggable: false,
                  restYaw: -.55,
                  camera: SceneCamera(
                    pitch: .4,
                    distance: double.infinity,
                    lookAtHeight: _tallestBar / 2 + 3,
                    // One mesh unit is one logical pixel.
                    extent: math.min(constraints.maxWidth, _height) / 2,
                  ),
                  mesh: chartBar(
                    height: _tallestBar * fraction,
                    width: math.min(22, constraints.maxWidth * .5),
                    color: reached
                        ? const Color(0xFF0FB880)
                        : const Color(0xFF4A9FE8),
                    cap: reached ? _gold : null,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            locales.narrowWeekdays[day.weekday % 7],
            style: const TextStyle(color: slate),
          ),
        ],
      ),
    );
  }
}
