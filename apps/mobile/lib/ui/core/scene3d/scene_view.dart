import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'mesh.dart';
import 'scene_painter.dart';

/// Shows a [Mesh] the user can turn by dragging sideways.
///
/// Motion always comes to rest, so an idle scene costs no battery. With
/// animations turned off in system settings the scene appears at its resting
/// angle straight away.
class SceneView extends StatefulWidget {
  const SceneView({
    required this.mesh,
    this.camera = const SceneCamera(),
    this.restYaw = 0,
    this.entranceTurn = 0,
    this.draggable = true,
    this.springBack = false,
    this.spinOnTap = false,
    this.shadow = false,
    this.overlay,
    super.key,
  });

  final Mesh mesh;
  final SceneCamera camera;
  final double restYaw;

  /// How far the scene turns, in radians, as it first appears.
  final double entranceTurn;
  final bool draggable;

  /// Return to [restYaw] after a drag instead of coasting to a stop.
  final bool springBack;
  final bool spinOnTap;
  final bool shadow;

  /// Builds a flat widget on top of the scene for the current angle.
  final Widget Function(BuildContext context, double yaw)? overlay;

  @override
  State<SceneView> createState() => _SceneViewState();
}

class _SceneViewState extends State<SceneView>
    with SingleTickerProviderStateMixin {
  late final _yaw = AnimationController.unbounded(
    vsync: this,
    value: widget.restYaw,
  );
  bool _entered = false;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    if (widget.entranceTurn != 0 && !_still) {
      _yaw.value = widget.restYaw - widget.entranceTurn;
      _yaw.animateTo(
        widget.restYaw,
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _yaw.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details) =>
      _yaw.value += details.delta.dx * .012;

  void _release(DragEndDetails details) {
    final velocity = (details.primaryVelocity ?? 0) * .012;
    if (widget.springBack) {
      if (_still) {
        _yaw.value = widget.restYaw;
        return;
      }
      _yaw.animateWith(
        SpringSimulation(
          SpringDescription.withDampingRatio(mass: 1, stiffness: 90, ratio: .6),
          _yaw.value,
          widget.restYaw,
          velocity,
        ),
      );
    } else if (!_still) {
      _yaw.animateWith(FrictionSimulation(.08, _yaw.value, velocity));
    }
  }

  void _spin() {
    if (_still || _yaw.isAnimating) return;
    _yaw.animateTo(
      _yaw.value + 2 * math.pi,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final overlay = widget.overlay;
    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.spinOnTap ? _spin : null,
        onHorizontalDragStart: widget.draggable ? (_) => _yaw.stop() : null,
        onHorizontalDragUpdate: widget.draggable ? _drag : null,
        onHorizontalDragEnd: widget.draggable ? _release : null,
        child: CustomPaint(
          painter: ScenePainter(
            mesh: widget.mesh,
            camera: widget.camera,
            yaw: _yaw,
            shadow: widget.shadow,
          ),
          child: overlay == null
              ? const SizedBox.expand()
              : AnimatedBuilder(
                  animation: _yaw,
                  builder: (context, _) => overlay(context, _yaw.value),
                ),
        ),
      ),
    );
  }
}
