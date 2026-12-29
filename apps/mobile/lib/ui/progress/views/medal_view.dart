import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/game.dart';
import '../../core/scene3d/models.dart';
import '../../core/scene3d/scene_painter.dart';
import '../../core/scene3d/scene_view.dart';
import 'progress_labels.dart';

/// A 3D medal. Tap it to spin it.
class MedalView extends StatelessWidget {
  const MedalView({
    required this.kind,
    required this.earned,
    this.size = 84,
    super.key,
  });

  final AchievementKind kind;
  final bool earned;
  final double size;

  static const _pitch = .16;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: SceneView(
        mesh: medal(earned: earned),
        camera: const SceneCamera(pitch: _pitch, extent: 1.12, distance: 6),
        restYaw: -.3,
        entranceTurn: earned ? math.pi * 2 : 0,
        draggable: false,
        spinOnTap: earned,
        overlay: (context, yaw) {
          // The icon is on both faces, so show whichever one is in front.
          final turn = math.cos(yaw) >= 0 ? yaw : yaw + math.pi;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..rotateX(-_pitch)
              ..rotateY(-turn),
            child: Icon(
              earned ? achievementIcon(kind) : Icons.lock_outline_rounded,
              size: size * .42,
              color: earned ? const Color(0xFF8A5A0B) : const Color(0xFF776F85),
            ),
          );
        },
      ),
    ),
  );
}
