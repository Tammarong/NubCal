import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// A rounded tile. It is gray on the white sheet and white on a gray page.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = fog,
    this.radius = 26,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class WellnessHero extends StatelessWidget {
  const WellnessHero({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: skyGradient),
    child: child,
  );
}

/// The white sheet that rises over the sky.
class WellnessPanel extends StatelessWidget {
  const WellnessPanel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: skyMid,
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
      child: ColoredBox(color: Colors.white, child: child),
    ),
  );
}

class WellnessHeading extends StatelessWidget {
  const WellnessHeading(this.title, {this.caption, this.trailing, super.key});

  final String title;
  final String? caption;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 14, 24),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(color: Colors.white),
              ),
              if (caption != null) ...[
                const SizedBox(height: 4),
                Text(
                  caption!,
                  style: const TextStyle(color: skyText, fontSize: 16),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class WellnessScrollPage extends StatelessWidget {
  const WellnessScrollPage({
    required this.heading,
    required this.children,
    super.key,
  });

  final Widget heading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WellnessHero(child: heading),
        WellnessPanel(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              26,
              20,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}

class WellnessIconButton extends StatelessWidget {
  const WellnessIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.emphasized = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    icon: Icon(icon),
    tooltip: tooltip,
    style: IconButton.styleFrom(
      minimumSize: const Size.square(48),
      foregroundColor: emphasized ? ink : Colors.white,
      backgroundColor: emphasized ? Colors.white : skyGlass,
      disabledForegroundColor: const Color(0x8AFFFFFF),
      disabledBackgroundColor: skyGlass,
    ),
  );
}

/// The translucent hexagon in the corner of a sky heading.
class HexButton extends StatelessWidget {
  const HexButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: tooltip,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    icon: CustomPaint(
      painter: const _HexPainter(),
      child: SizedBox(
        width: 34,
        height: 38,
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    ),
  );
}

class _HexPainter extends CustomPainter {
  const _HexPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 4.0;
    final box = (Offset.zero & size).deflate(inset);
    final quarter = box.height / 4;
    final path = Path()
      ..addPolygon([
        box.topCenter,
        box.topRight + Offset(0, quarter),
        box.bottomRight - Offset(0, quarter),
        box.bottomCenter,
        box.bottomLeft - Offset(0, quarter),
        box.topLeft + Offset(0, quarter),
      ], true);
    // A round-jointed stroke in a flattened layer rounds the corners.
    canvas
      ..saveLayer(Offset.zero & size, Paint()..color = const Color(0x85FFFFFF))
      ..drawPath(path, Paint()..color = Colors.white)
      ..drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = inset * 2,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_HexPainter old) => false;
}

/// Keeps content out of the status bar, which continues the sky.
class WellnessSafeArea extends StatelessWidget {
  const WellnessSafeArea({
    required this.child,
    this.protectBottom = false,
    super.key,
  });

  final Widget child;
  final bool protectBottom;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: lightStatusBar,
    child: ColoredBox(
      color: skyTop,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            top: false,
            bottom: protectBottom,
            child: ContentRail(child: child),
          ),
        ),
      ),
    ),
  );
}

/// A round icon badge.
class TraitIcon extends StatelessWidget {
  const TraitIcon(
    this.icon, {
    this.background = Colors.white,
    this.foreground = accent,
    super.key,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: Icon(icon, color: foreground, size: 21),
  );
}

class ContentRail extends StatelessWidget {
  const ContentRail({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: child,
    ),
  );
}
