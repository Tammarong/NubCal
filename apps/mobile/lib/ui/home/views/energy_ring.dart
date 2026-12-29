import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/scene3d/models.dart';
import '../../core/scene3d/scene_painter.dart';
import '../../core/scene3d/scene_view.dart';
import '../../core/theme/theme.dart';

/// Calories logged inside a 3D ring that fills toward the daily target.
class EnergyRing extends StatelessWidget {
  const EnergyRing({required this.total, required this.target, super.key});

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
        : const Duration(milliseconds: 700);
    return Semantics(
      label: number == null
          ? 'Calorie total unavailable'
          : '$value kilocalories logged',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 190,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: ratio),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, progress, label) => SceneView(
            mesh: progressRing(progress),
            camera: const SceneCamera(pitch: .32, extent: 1.18, distance: 6),
            entranceTurn: 1.1,
            springBack: true,
            overlay: (_, _) => label!,
          ),
          child: Padding(
            padding: const EdgeInsets.all(34),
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
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'kcal logged',
                      style: TextStyle(
                        color: heroSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
