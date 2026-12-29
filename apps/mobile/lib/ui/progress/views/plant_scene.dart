import 'package:flutter/material.dart';

import '../../../domain/models/game.dart';
import '../../core/scene3d/models.dart';
import '../../core/scene3d/scene_painter.dart';
import '../../core/scene3d/scene_view.dart';

/// Moves closer while the plant is small.
SceneCamera plantCamera(PlantStage stage) => switch (stage) {
  PlantStage.seedling || PlantStage.sprout => const SceneCamera(
    pitch: .34,
    extent: 1.28,
    lookAtHeight: .02,
  ),
  PlantStage.flourishing => const SceneCamera(
    pitch: .3,
    extent: 1.62,
    lookAtHeight: .42,
  ),
  _ => const SceneCamera(pitch: .3, extent: 1.5, lookAtHeight: .32),
};

/// The user's 3D plant. It grows with the level and lights one lamp for each
/// day of the current streak, up to seven.
class PlantScene extends StatelessWidget {
  const PlantScene({required this.progress, super.key});

  final GameProgress progress;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: '${progress.stage.label} plant',
    child: SceneView(
      key: ValueKey(progress.stage),
      mesh: plantIsland(progress.stage, litLamps: progress.streak),
      camera: plantCamera(progress.stage),
      entranceTurn: 2.4,
      shadow: true,
    ),
  );
}
