import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'mesh.dart';

/// Where the viewer stands. [extent] is the number of mesh units from the
/// center to the nearest edge of the canvas.
class SceneCamera {
  const SceneCamera({
    this.pitch = 0,
    this.extent = 1.4,
    this.distance = 7,
    this.lookAtHeight = 0,
  });

  final double pitch;
  final double extent;

  /// Use [double.infinity] for a view without perspective.
  final double distance;
  final double lookAtHeight;
}

/// Triangles in drawing order, projected and lit for one camera angle.
class ProjectedMesh {
  ProjectedMesh(this.positions, this.colors);

  final Float32List positions;
  final Int32List colors;

  int get triangleCount => positions.length ~/ 6;
}

ProjectedMesh projectMesh(
  Mesh mesh,
  Size size,
  SceneCamera camera,
  double yaw,
) {
  final count = mesh.triangleCount;
  final cosYaw = math.cos(yaw), sinYaw = math.sin(yaw);
  final cosPitch = math.cos(camera.pitch), sinPitch = math.sin(camera.pitch);
  final scale = size.shortestSide / 2 / camera.extent;
  final centerX = size.width / 2, centerY = size.height / 2;

  final screen = Float32List(count * 6);
  final shades = Int32List(count * 3);
  final depths = Float32List(count);
  final visible = <int>[];

  for (var triangle = 0; triangle < count; triangle++) {
    var depth = 0.0;
    for (var corner = 0; corner < 3; corner++) {
      final source = triangle * 9 + corner * 3;
      final x = mesh.positions[source];
      final y = mesh.positions[source + 1] - camera.lookAtHeight;
      final z = mesh.positions[source + 2];
      final turnedX = x * cosYaw + z * sinYaw;
      final turnedZ = z * cosYaw - x * sinYaw;
      final viewY = y * cosPitch - turnedZ * sinPitch;
      final viewZ = y * sinPitch + turnedZ * cosPitch;
      final near = camera.distance.isFinite
          ? camera.distance / math.max(.1, camera.distance - viewZ)
          : 1.0;
      screen[triangle * 6 + corner * 2] = centerX + turnedX * scale * near;
      screen[triangle * 6 + corner * 2 + 1] = centerY - viewY * scale * near;
      depth += viewZ;
    }
    final at = triangle * 6;
    final area =
        (screen[at + 2] - screen[at]) * (screen[at + 5] - screen[at + 1]) -
        (screen[at + 4] - screen[at]) * (screen[at + 3] - screen[at + 1]);
    // Screen y points down, so faces turned to the viewer have negative area.
    if (area >= 0) continue;
    depths[triangle] = depth;
    visible.add(triangle);
    for (var corner = 0; corner < 3; corner++) {
      final source = triangle * 9 + corner * 3;
      final x = mesh.normals[source];
      final y = mesh.normals[source + 1];
      final z = mesh.normals[source + 2];
      final turnedZ = z * cosYaw - x * sinYaw;
      shades[triangle * 3 + corner] = _shade(
        mesh.colors[triangle],
        mesh.materials[triangle],
        x * cosYaw + z * sinYaw,
        y * cosPitch - turnedZ * sinPitch,
        y * sinPitch + turnedZ * cosPitch,
      );
    }
  }

  // Painter's algorithm: far triangles first.
  visible.sort((a, b) => depths[a].compareTo(depths[b]));
  final positions = Float32List(visible.length * 6);
  final colors = Int32List(visible.length * 3);
  for (final (order, triangle) in visible.indexed) {
    positions.setRange(order * 6, order * 6 + 6, screen, triangle * 6);
    colors.setRange(order * 3, order * 3 + 3, shades, triangle * 3);
  }
  return ProjectedMesh(positions, colors);
}

// A key light above the viewer's left shoulder, and its highlight direction.
const _lightX = -.40, _lightY = .72, _lightZ = .57;
const _shineX = -.226, _shineY = .406, _shineZ = .886;

int _shade(int color, double material, double nx, double ny, double nz) {
  if (material == Mesh.glow) return color;
  final diffuse = math.max(0, nx * _lightX + ny * _lightY + nz * _lightZ);
  final light = .64 + .08 * ny + .42 * diffuse;
  final highlight = material == 0
      ? 0.0
      : material *
            200 *
            math.pow(
              math.max(0, nx * _shineX + ny * _shineY + nz * _shineZ),
              26,
            );
  int channel(int shift) =>
      (((color >> shift) & 0xFF) * light + highlight).clamp(0, 255).round();
  return (color & 0xFF000000) |
      channel(16) << 16 |
      channel(8) << 8 |
      channel(0);
}

class ScenePainter extends CustomPainter {
  ScenePainter({
    required this.mesh,
    required this.camera,
    required this.yaw,
    this.shadow = false,
  }) : super(repaint: yaw);

  final Mesh mesh;
  final SceneCamera camera;
  final Animation<double> yaw;
  final bool shadow;

  static final _white = Paint()..color = const Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (shadow) {
      final width = size.shortestSide * .56;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height * .93),
          width: width,
          height: width * .16,
        ),
        Paint()
          ..color = const Color(0x4D120A2E)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }
    final projected = projectMesh(mesh, size, camera, yaw.value);
    if (projected.triangleCount == 0) return;
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      projected.positions,
      colors: projected.colors,
    );
    canvas.drawVertices(vertices, BlendMode.modulate, _white);
    vertices.dispose();
  }

  @override
  bool shouldRepaint(ScenePainter old) =>
      mesh != old.mesh ||
      camera != old.camera ||
      yaw != old.yaw ||
      shadow != old.shadow;
}
