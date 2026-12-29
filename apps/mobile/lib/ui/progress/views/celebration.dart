import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/game.dart';
import '../../../domain/use_cases/game_rules.dart';
import '../../core/scene3d/models.dart';
import '../../core/scene3d/scene_view.dart';
import '../../core/theme/theme.dart';
import 'medal_view.dart';
import 'plant_scene.dart';

/// A new level opens a dialog. A medal alone only gets a short message, so
/// logging a meal is not interrupted.
void showMilestone(BuildContext context, Milestone milestone) {
  final level = milestone.newLevel;
  if (level != null) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) =>
            _LevelUpDialog(level: level, achievements: milestone.achievements),
      ),
    );
    return;
  }
  final names = milestone.achievements.map((kind) => kind.title).join(', ');
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        milestone.achievements.length == 1
            ? 'New medal: $names'
            : 'New medals: $names',
      ),
    ),
  );
}

class _LevelUpDialog extends StatelessWidget {
  const _LevelUpDialog({required this.level, required this.achievements});

  final int level;
  final List<AchievementKind> achievements;

  @override
  Widget build(BuildContext context) {
    final stage = PlantStage.forLevel(level);
    final grew = stage.fromLevel == level;
    return AlertDialog(
      scrollable: true,
      title: Text('Level $level', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: 190,
              width: 220,
              child: SceneView(
                mesh: plantIsland(stage, litLamps: streakLamps),
                camera: plantCamera(stage),
                entranceTurn: 5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            grew
                ? 'Your plant grew. New stage: ${stage.label}.'
                : 'Your logging and walking earned a new level.',
            textAlign: TextAlign.center,
          ),
          for (final kind in achievements) ...[
            const SizedBox(height: 14),
            MedalView(kind: kind, earned: true, size: 72),
            Text(
              'New medal: ${kind.title}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: slate),
            ),
          ],
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
