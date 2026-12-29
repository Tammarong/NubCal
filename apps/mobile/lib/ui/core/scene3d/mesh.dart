import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:vector_math/vector_math_64.dart';

typedef SurfacePoint = ({Vector3 position, Vector3 normal});

/// An immutable list of colored triangles, ready for the scene painter.
class Mesh {
  Mesh._(this.positions, this.normals, this.colors, this.materials);

  /// Nine values per triangle: x, y and z for each corner.
  final Float32List positions;
  final Float32List normals;

  /// One ARGB color per triangle.
  final Int32List colors;

  /// Shininess per triangle from 0 to 1, or [glow] for unlit triangles.
  final Float32List materials;

  static const glow = -1.0;

  int get triangleCount => colors.length;
}

/// Builds a [Mesh] from simple solids. The y axis points up, z to the viewer.
class MeshBuilder {
  final _positions = <double>[];
  final _normals = <double>[];
  final _colors = <int>[];
  final _materials = <double>[];

  Mesh build() => Mesh._(
    Float32List.fromList(_positions),
    Float32List.fromList(_normals),
    Int32List.fromList(_colors),
    Float32List.fromList(_materials),
  );

  void _triangle(
    SurfacePoint a,
    SurfacePoint b,
    SurfacePoint c,
    Color color,
    double material, {
    required bool faceted,
  }) {
    final face = (b.position - a.position).cross(c.position - a.position);
    if (face.length2 < 1e-12) return;
    face.normalize();
    // Wind every triangle outward so the painter can skip hidden faces.
    final outward = face.dot(a.normal + b.normal + c.normal) >= 0;
    final flat = outward ? face : -face;
    for (final point in outward ? [a, b, c] : [a, c, b]) {
      final normal = faceted ? flat : point.normal;
      _positions.addAll(point.position.storage);
      _normals.addAll(normal.storage);
    }
    _colors.add(color.toARGB32());
    _materials.add(material);
  }

  /// Samples [point] over a [columns] by [rows] grid with u and v in 0..1.
  void surface({
    required int columns,
    required int rows,
    required SurfacePoint Function(double u, double v) point,
    required Color Function(double u, double v) color,
    double shine = 0,
    bool faceted = false,
    Matrix4? transform,
  }) {
    final normalMatrix = transform == null
        ? null
        : (Matrix4.inverted(transform)..transpose());
    final grid = [
      for (var row = 0; row <= rows; row++)
        [
          for (var column = 0; column <= columns; column++)
            () {
              final sample = point(column / columns, row / rows);
              if (transform == null) return sample;
              return (
                position: transform.transformed3(sample.position),
                normal: normalMatrix!.rotated3(sample.normal)..normalize(),
              );
            }(),
        ],
    ];
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final a = grid[row][column];
        final b = grid[row][column + 1];
        final c = grid[row + 1][column + 1];
        final d = grid[row + 1][column];
        final tint = color((column + .5) / columns, (row + .5) / rows);
        _triangle(a, b, c, tint, shine, faceted: faceted);
        _triangle(a, c, d, tint, shine, faceted: faceted);
      }
    }
  }

  void sphere({
    required Color color,
    double radius = 1,
    Vector3? center,
    Matrix4? transform,
    double shine = 0,
    bool faceted = false,
    int segments = 12,
  }) {
    final base = transform?.clone() ?? Matrix4.identity();
    if (center != null) base.translateByVector3(center);
    surface(
      columns: segments,
      rows: math.max(4, segments * 2 ~/ 3),
      shine: shine,
      faceted: faceted,
      transform: base,
      color: (_, _) => color,
      point: (u, v) {
        final around = u * 2 * math.pi;
        final down = v * math.pi;
        final normal = Vector3(
          math.sin(down) * math.cos(around),
          math.cos(down),
          math.sin(down) * math.sin(around),
        );
        return (position: normal * radius, normal: normal);
      },
    );
  }

  /// Spins a bottom-to-top outline of (radius, height) around the y axis.
  void lathe(
    List<(double, double)> outline, {
    required Color color,
    int segments = 16,
    double shine = 0,
    bool faceted = false,
    double wobble = 0,
    Matrix4? transform,
  }) {
    for (var index = 0; index + 1 < outline.length; index++) {
      final (r0, y0) = outline[index];
      final (r1, y1) = outline[index + 1];
      final length = math.sqrt(math.pow(r1 - r0, 2) + math.pow(y1 - y0, 2));
      if (length == 0) continue;
      surface(
        columns: segments,
        rows: 1,
        shine: shine,
        faceted: faceted,
        transform: transform,
        color: (_, _) => color,
        point: (u, v) {
          final around = (u == 1 ? 0 : u) * 2 * math.pi;
          final ring = index + v;
          // Uneven rims make rock and soil look less machined.
          final bump = 1 + wobble * math.sin(around * 5 + ring * 2.1);
          final radius = (r0 + (r1 - r0) * v) * bump;
          final slope = (y1 - y0) / length;
          return (
            position: Vector3(
              radius * math.cos(around),
              y0 + (y1 - y0) * v,
              radius * math.sin(around),
            ),
            normal: Vector3(
              slope * math.cos(around),
              (r0 - r1) / length,
              slope * math.sin(around),
            ),
          );
        },
      );
    }
  }

  /// A tube bent around the z axis, clockwise from the top.
  /// [from] and [to] are fractions of a full turn.
  void ringArc({
    required double from,
    required double to,
    required double tube,
    required Color Function(double along) color,
    double radius = 1,
    double shine = 0,
    int segments = 72,
  }) {
    if (to <= from) return;
    surface(
      columns: math.max(1, ((to - from) * segments).ceil()),
      rows: 12,
      shine: shine,
      color: (u, _) => color(from + (to - from) * u),
      point: (u, v) {
        final turn = (from + (to - from) * u) * 2 * math.pi;
        final outward = Vector3(math.sin(turn), math.cos(turn), 0);
        final around = v * 2 * math.pi;
        final normal =
            outward * math.cos(around) + Vector3(0, 0, math.sin(around));
        return (position: outward * radius + normal * tube, normal: normal);
      },
    );
  }

  /// Rounds off one end of a [ringArc]. [direction] is 1 for the leading end
  /// and -1 for the starting end.
  void ringCap({
    required double at,
    required double direction,
    required double tube,
    required Color color,
    double radius = 1,
    double shine = 0,
  }) {
    final turn = at * 2 * math.pi;
    final outward = Vector3(math.sin(turn), math.cos(turn), 0);
    final onward = Vector3(math.cos(turn), -math.sin(turn), 0) * direction;
    surface(
      columns: 12,
      rows: 5,
      shine: shine,
      color: (_, _) => color,
      point: (u, v) {
        final around = u * 2 * math.pi, forward = v * math.pi / 2;
        final side =
            outward * math.cos(around) + Vector3(0, 0, math.sin(around));
        final normal = side * math.cos(forward) + onward * math.sin(forward);
        return (position: outward * radius + normal * tube, normal: normal);
      },
    );
  }

  void box({
    required Vector3 center,
    required Vector3 size,
    required Color color,
    double shine = 0,
  }) {
    final half = size * .5;
    for (var axis = 0; axis < 3; axis++) {
      for (final side in const [-1.0, 1.0]) {
        final normal = Vector3.zero()..[axis] = side;
        surface(
          columns: 1,
          rows: 1,
          shine: shine,
          color: (_, _) => color,
          point: (u, v) {
            final corner = Vector3.zero()
              ..[axis] = side
              ..[(axis + 1) % 3] = u * 2 - 1
              ..[(axis + 2) % 3] = v * 2 - 1;
            corner.multiply(half);
            return (position: center + corner, normal: normal);
          },
        );
      }
    }
  }
}
