import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/game.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../../progress/views/plant_scene.dart';
import '../../progress/views/progress_labels.dart';
import '../../progress/views/xp_bar.dart';

/// Level, streak and plant at a glance. Opens the Progress screen.
class ProgressCard extends StatelessWidget {
  const ProgressCard({required this.progress, super.key});

  final GameProgress progress;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      hint: 'Opens your progress',
      child: SurfaceCard(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => context.push('/progress'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 84,
                    height: 92,
                    child: IgnorePointer(child: PlantScene(progress: progress)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Level ${progress.level} · ${progress.stage.label}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          streakLabel(progress),
                          style: const TextStyle(color: plum),
                        ),
                        const SizedBox(height: 8),
                        XpBar(progress: progress),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded, color: plum),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
