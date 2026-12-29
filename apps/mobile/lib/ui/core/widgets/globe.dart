import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme.dart';

Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// A glass globe whose rim lights up clockwise as [ratio] goes from 0 to 1.
class Globe extends StatelessWidget {
  const Globe({
    required this.ratio,
    required this.child,
    this.size = 264,
    super.key,
  });

  final double ratio;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
      duration: motion(context, 1100),
      curve: Curves.easeInOutCubic,
      builder: (context, value, child) =>
          CustomPaint(painter: _GlobePainter(value), child: child),
      child: ClipOval(child: child),
    ),
  );
}

class _GlobePainter extends CustomPainter {
  const _GlobePainter(this.ratio);

  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x0FFFFFFF), Color(0x08FFFFFF), Color(0x24A5E4FF)],
            stops: [0, .72, 1],
          ).createShader(circle),
      )
      // Light gathers along the top of the glass.
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, .34),
            radius: .67,
            colors: [Color(0x006FD0F7), Color(0x006FD0F7), Color(0x9E6FD0F7)],
            stops: [0, .62, 1],
          ).createShader(circle),
      )
      ..drawCircle(
        center,
        radius - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xB38FD0F5),
      );
    if (ratio <= 0) return;
    final rim = Rect.fromCircle(center: center, radius: radius - 1.5);
    const start = -math.pi / 2;
    canvas.drawArc(
      rim,
      start,
      ratio * 2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = const SweepGradient(
          colors: [glow, mint, mint],
          stops: [0, .45, 1],
          transform: GradientRotation(start),
        ).createShader(rim),
    );
    final angle = start + ratio * 2 * math.pi;
    final head = center + Offset.fromDirection(angle, radius - 1.5);
    canvas
      ..drawCircle(
        head,
        9,
        Paint()
          ..color = const Color(0xB3FFFFFF)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawCircle(head, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GlobePainter old) => old.ratio != ratio;
}

/// A number that counts up to its value.
class CountUp extends StatelessWidget {
  const CountUp({
    required this.value,
    required this.format,
    this.style,
    super.key,
  });

  final int value;
  final String Function(int value) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: motion(context, 1100),
    curve: Curves.easeInOutCubic,
    builder: (context, number, _) => Text(format(number.round()), style: style),
  );
}

/// The apple mark.
class AppleMark extends StatelessWidget {
  const AppleMark({this.size = 24, this.color = Colors.white, super.key});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ApplePainter(color));
}

class _ApplePainter extends CustomPainter {
  const _ApplePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()..color = color;
    canvas
      ..drawPath(
        Path()
          ..moveTo(12, 7.6)
          ..cubicTo(9.2, 5.6, 3.4, 6.2, 3.4, 12.4)
          ..cubicTo(3.4, 17.6, 7, 22.4, 9.6, 22.4)
          ..cubicTo(10.7, 22.4, 11.2, 21.8, 12, 21.8)
          ..cubicTo(12.8, 21.8, 13.3, 22.4, 14.4, 22.4)
          ..cubicTo(17, 22.4, 20.6, 17.6, 20.6, 12.4)
          ..cubicTo(20.6, 6.2, 14.8, 5.6, 12, 7.6)
          ..close(),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(12.4, 6)
          ..cubicTo(12.2, 3.2, 14, 1.4, 16.8, 1.4)
          ..cubicTo(17, 4.2, 15.2, 6, 12.4, 6)
          ..close(),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(11.4, 5.8)
          ..cubicTo(8.8, 5.8, 7.4, 4.6, 7.4, 2.4)
          ..cubicTo(9.8, 2.4, 11.4, 3.6, 11.4, 5.8)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(_ApplePainter old) => old.color != color;
}
