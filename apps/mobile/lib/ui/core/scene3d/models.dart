import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:vector_math/vector_math_64.dart';

import '../../../domain/models/game.dart';
import 'mesh.dart';

const _grass = Color(0xFF6CC08B);
const _soil = Color(0xFFB08A74);
const _soilDark = Color(0xFF94705F);
const _bark = Color(0xFF9A7258);
const _leafLight = Color(0xFF7FD69B);
const _leafMid = Color(0xFF55B57D);
const _leafDeep = Color(0xFF3C9A70);
const _petal = Color(0xFFFFA9CF);
const _pollen = Color(0xFFFFD66B);
const _fruit = Color(0xFFFF9A5C);
const _lampOn = Color(0xFFFFE08A);
const _lampOff = Color(0xFFD6CFE8);

const streakLamps = 7;

final _plants = <(PlantStage, int), Mesh>{};

/// A floating island with the user's plant and one lamp per streak day.
Mesh plantIsland(PlantStage stage, {int litLamps = 0}) {
  final lit = litLamps.clamp(0, streakLamps);
  return _plants.putIfAbsent((stage, lit), () => _buildPlant(stage, lit));
}

Mesh _buildPlant(PlantStage stage, int litLamps) {
  final builder = MeshBuilder()
    ..lathe(
      const [(0, -1.05), (.34, -.82), (.66, -.48), (.92, -.2), (.94, -.1)],
      color: _soilDark,
      segments: 14,
      faceted: true,
      wobble: .05,
    )
    ..lathe(
      const [(.86, -.22), (1.04, -.05)],
      color: _soil,
      segments: 14,
      faceted: true,
    )
    ..lathe(
      const [(1.04, -.05), (1.08, .03), (.98, .1), (0, .13)],
      color: _grass,
      segments: 20,
      faceted: true,
    );
  for (var index = 0; index < streakLamps; index++) {
    final angle = index * 2 * math.pi / streakLamps + .35;
    final x = math.cos(angle) * .88, z = math.sin(angle) * .88;
    builder
      ..box(
        center: Vector3(x, .19, z),
        size: Vector3(.035, .18, .035),
        color: _soilDark,
      )
      ..sphere(
        center: Vector3(x, .32, z),
        radius: .062,
        color: index < litLamps ? _lampOn : _lampOff,
        shine: index < litLamps ? Mesh.glow : .3,
        segments: 10,
      );
  }
  switch (stage) {
    case PlantStage.seedling:
      _stem(builder, height: .36, radius: .04, color: _leafMid);
      _leaves(builder, count: 2, height: .48, length: .4, lift: .5);
    case PlantStage.sprout:
      _stem(builder, height: .56, radius: .038, color: _leafMid);
      _leaves(builder, count: 3, height: .34, length: .4, lift: .35);
      _leaves(builder, count: 3, height: .66, length: .32, lift: .75, turn: 1);
    case PlantStage.sapling:
      _stem(builder, height: .62, radius: .06, color: _bark);
      _crown(builder, const [
        (0, .98, 0, .36, _leafMid),
        (-.24, .8, .1, .24, _leafDeep),
        (.24, .82, -.06, .25, _leafLight),
      ]);
    case PlantStage.flowering:
      _stem(builder, height: .68, radius: .075, color: _bark);
      _crown(builder, _wideCrown);
      _flowers(builder);
    case PlantStage.flourishing:
      _stem(builder, height: .8, radius: .1, color: _bark);
      _crown(builder, const [
        ..._wideCrown,
        (0, 1.52, 0, .3, _leafLight),
        (.1, 1.0, -.42, .3, _leafDeep),
      ]);
      _flowers(builder);
      for (final (x, y, z) in const [
        (.5, .9, .3),
        (-.52, .88, .22),
        (.12, .82, .5),
        (-.2, 1.3, .42),
        (.36, 1.32, -.34),
        (-.4, 1.0, -.42),
      ]) {
        builder.sphere(
          center: Vector3(x, y, z),
          radius: .08,
          color: _fruit,
          shine: .6,
        );
      }
  }
  return builder.build();
}

const _wideCrown = [
  (0.0, 1.2, 0.0, .42, _leafMid),
  (-.36, .98, .08, .32, _leafDeep),
  (.36, 1.0, .02, .33, _leafLight),
  (.02, .96, .34, .3, _leafMid),
];

void _stem(
  MeshBuilder builder, {
  required double height,
  required double radius,
  required Color color,
}) => builder.lathe(
  [
    (radius * 1.5, .1),
    (radius, .2),
    (radius * .7, .12 + height),
    (0, .14 + height),
  ],
  color: color,
  segments: 10,
);

void _leaves(
  MeshBuilder builder, {
  required int count,
  required double height,
  required double length,
  required double lift,
  double turn = 0,
}) {
  for (var index = 0; index < count; index++) {
    builder.sphere(
      color: index.isEven ? _leafLight : _leafMid,
      shine: .15,
      transform: Matrix4.translationValues(0, height, 0)
        ..rotateY(turn + index * 2 * math.pi / count)
        ..rotateZ(lift)
        ..translateByVector3(Vector3(length * .9, 0, 0))
        ..scaleByVector3(Vector3(length, length * .14, length * .46)),
    );
  }
}

void _crown(
  MeshBuilder builder,
  List<(double, double, double, double, Color)> clumps,
) {
  for (final (x, y, z, radius, color) in clumps) {
    builder.sphere(
      center: Vector3(x, y, z),
      radius: radius,
      color: color,
      faceted: true,
      segments: 11,
    );
  }
}

void _flowers(MeshBuilder builder) {
  for (final (x, y, z) in const [
    (.18, 1.46, .36),
    (-.3, 1.2, .38),
    (.58, 1.16, .26),
    (.1, 1.02, .64),
    (-.62, 1.08, .26),
    (.3, 1.3, -.4),
    (-.36, 1.22, -.32),
  ]) {
    final center = Vector3(x, y, z);
    for (var index = 0; index < 5; index++) {
      final angle = index * 2 * math.pi / 5;
      builder.sphere(
        center:
            center + Vector3(math.cos(angle) * .062, math.sin(angle) * .062, 0),
        radius: .046,
        color: _petal,
        segments: 7,
      );
    }
    builder.sphere(
      center: center + Vector3(0, 0, z < 0 ? -.035 : .035),
      radius: .038,
      color: _pollen,
      segments: 7,
    );
  }
}

/// A thick ring that fills clockwise from the top.
Mesh progressRing(double fraction) {
  final filled = fraction.clamp(0.0, 1.0);
  const capGap = .0135;
  const start = Color(0xFFD9C6FF), end = Color(0xFFA5F0CC);
  final builder = MeshBuilder()
    ..ringArc(
      // Stop where the thin track meets the rounded caps.
      from: filled > 0 ? filled + capGap : 0,
      to: filled > 0 ? 1 - capGap : 1,
      tube: .075,
      color: (_) => const Color(0xFF7A72C8),
      shine: .25,
    )
    ..ringArc(
      from: 0,
      to: filled,
      tube: .115,
      color: (along) => Color.lerp(start, end, along)!,
      shine: .7,
    );
  if (filled > 0 && filled < 1) {
    for (final (at, direction) in [(0.0, -1.0), (filled, 1.0)]) {
      builder.ringCap(
        at: at,
        direction: direction,
        tube: .115,
        color: Color.lerp(start, end, at)!,
        shine: .7,
      );
    }
  }
  return builder.build();
}

final _coins = <bool, Mesh>{};

/// A medal that faces the viewer. Locked medals are plain gray.
Mesh medal({required bool earned}) => _coins.putIfAbsent(earned, () {
  final rim = earned ? const Color(0xFFF2B53C) : const Color(0xFFB9B2C6);
  final face = earned ? const Color(0xFFFFD873) : const Color(0xFFD5D0DD);
  final facing = Matrix4.rotationX(math.pi / 2);
  final shine = earned ? .6 : .15;
  return (MeshBuilder()
        ..lathe(
          const [(0, -.07), (.76, -.07)],
          color: face,
          segments: 40,
          shine: shine * .4,
          transform: facing,
        )
        ..lathe(
          const [
            (.76, -.07),
            (.82, -.13),
            (.94, -.13),
            (1, -.08),
            (1, .08),
            (.94, .13),
            (.82, .13),
            (.76, .07),
          ],
          color: rim,
          segments: 40,
          shine: shine,
          transform: facing,
        )
        ..lathe(
          const [(.76, .07), (0, .07)],
          color: face,
          segments: 40,
          shine: shine * .4,
          transform: facing,
        ))
      .build();
});

/// One chart column, measured in logical pixels and standing on y = 0.
Mesh chartBar({
  required double height,
  required double width,
  required Color color,
  Color? cap,
}) {
  const base = 5.0, capHeight = 5.0;
  final builder = MeshBuilder()
    ..box(
      center: Vector3(0, base / 2, 0),
      size: Vector3(width * 1.3, base, width * 1.3),
      color: const Color(0xFFE4D9F6),
    );
  if (height > 0) {
    builder.box(
      center: Vector3(0, base + height / 2, 0),
      size: Vector3(width, height, width),
      color: color,
    );
    if (cap != null) {
      builder.box(
        center: Vector3(0, base + height + capHeight / 2, 0),
        size: Vector3(width, capHeight, width),
        color: cap,
      );
    }
  }
  return builder.build();
}
