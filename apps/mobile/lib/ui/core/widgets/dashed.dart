import 'package:flutter/material.dart';

/// Strokes [path] with short dashes.
void drawDashed(
  Canvas canvas,
  Path path,
  Paint paint, {
  double dash = 4,
  double gap = 4,
}) {
  for (final metric in path.computeMetrics()) {
    // Stretch the gaps slightly so the pattern closes without a seam.
    final count = (metric.length / (dash + gap)).floor().clamp(1, 1000);
    final step = metric.length / count;
    for (var index = 0; index < count; index++) {
      canvas.drawPath(
        metric.extractPath(index * step, index * step + dash),
        paint,
      );
    }
  }
}

/// A pill with a dashed outline, usable as any Material shape.
class DashedStadiumBorder extends OutlinedBorder {
  const DashedStadiumBorder({super.side});

  @override
  DashedStadiumBorder copyWith({BorderSide? side}) =>
      DashedStadiumBorder(side: side ?? this.side);

  @override
  ShapeBorder scale(double t) => DashedStadiumBorder(side: side.scale(t));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      const StadiumBorder().getOuterPath(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    drawDashed(
      canvas,
      getOuterPath(rect.deflate(side.width / 2)),
      side.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DashedStadiumBorder && other.side == side;

  @override
  int get hashCode => side.hashCode;
}

/// A dashed circle around [child].
class DashedCircle extends StatelessWidget {
  const DashedCircle({
    required this.size,
    required this.color,
    this.child,
    super.key,
  });

  final double size;
  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: ShapeDecoration(
      shape: DashedStadiumBorder(side: BorderSide(color: color, width: 1.1)),
    ),
    child: child,
  );
}
