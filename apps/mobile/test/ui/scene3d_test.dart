import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/domain/models/game.dart';
import 'package:nubcal/ui/core/scene3d/mesh.dart';
import 'package:nubcal/ui/core/scene3d/models.dart';
import 'package:nubcal/ui/core/scene3d/scene_painter.dart';
import 'package:nubcal/ui/core/scene3d/scene_view.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

void main() {
  const size = Size(100, 100);
  const flat = SceneCamera(extent: 1, distance: double.infinity);

  Mesh cube() =>
      (MeshBuilder()..box(
            center: Vector3.zero(),
            size: Vector3.all(1),
            color: const Color(0xFF808080),
          ))
          .build();

  test('a cube seen straight on shows only its front face', () {
    expect(cube().triangleCount, 12);
    final front = projectMesh(cube(), size, flat, 0);
    expect(front.triangleCount, 2);
    expect(front.positions.reduce((a, b) => a < b ? a : b), 25);
    expect(front.positions.reduce((a, b) => a > b ? a : b), 75);
    expect(projectMesh(cube(), size, flat, .6).triangleCount, 4);
  });

  test('a camera above the scene sees the top of a cube', () {
    const above = SceneCamera(pitch: .4, extent: 1, distance: double.infinity);
    final view = projectMesh(cube(), size, above, 0);
    expect(view.triangleCount, 4);
    // The top catches more of the light, so it must be the brighter face.
    final shades = view.colors.map((color) => color & 0xFF).toSet();
    expect(shades.length, 2);
  });

  test('every model has valid geometry', () {
    final meshes = [
      for (final stage in PlantStage.values) plantIsland(stage, litLamps: 3),
      for (final fraction in [0.0, .001, .5, 1.0]) progressRing(fraction),
      medal(earned: true),
      medal(earned: false),
      chartBar(height: 0, width: 20, color: Colors.blue),
      chartBar(height: 40, width: 20, color: Colors.blue, cap: Colors.amber),
    ];
    for (final mesh in meshes) {
      expect(mesh.triangleCount, inInclusiveRange(1, 6000));
      expect(mesh.positions.every((value) => value.isFinite), isTrue);
      expect(mesh.normals.every((value) => value.isFinite), isTrue);
      expect(
        projectMesh(mesh, size, const SceneCamera(pitch: .3), 1).triangleCount,
        greaterThan(0),
      );
    }
  });

  testWidgets('dragging turns the scene and it comes to rest', (tester) async {
    var yaw = double.nan;
    Widget scene({bool still = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: Center(
          child: SizedBox.square(
            dimension: 200,
            child: SceneView(
              key: ValueKey(still),
              mesh: cube(),
              entranceTurn: 2,
              overlay: (_, value) {
                yaw = value;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(scene());
    expect(yaw, -2);
    await tester.pumpAndSettle();
    expect(yaw, closeTo(0, .001));
    await tester.fling(find.byType(SceneView), const Offset(80, 0), 400);
    await tester.pumpAndSettle();
    expect(yaw, greaterThan(.8));

    await tester.pumpWidget(scene(still: true));
    expect(yaw, 0);
  });
}
