import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A35215B),
          blurRadius: 22,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Padding(padding: padding, child: child),
  );
}

class WellnessHero extends StatelessWidget {
  const WellnessHero({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: wellnessGradient),
    child: child,
  );
}

class WellnessPanel extends StatelessWidget {
  const WellnessPanel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: wellnessBlue,
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: ColoredBox(color: canvas, child: child),
    ),
  );
}

class WellnessHeading extends StatelessWidget {
  const WellnessHeading(
    this.title, {
    this.caption,
    required this.icon,
    this.iconColor = heroSecondary,
    super.key,
  });

  final String title;
  final String? caption;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
    child: Row(
      children: [
        ExcludeSemantics(
          child: TraitIcon(icon, background: heroGlass, foreground: iconColor),
        ),
        const SizedBox(width: 12),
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
                Text(caption!, style: const TextStyle(color: heroSecondary)),
              ],
            ],
          ),
        ),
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
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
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
      foregroundColor: emphasized ? wellnessIndigo : Colors.white,
      backgroundColor: emphasized ? heroSecondary : heroGlass,
      disabledForegroundColor: const Color(0x8AD9CAFF),
      disabledBackgroundColor: heroGlass,
    ),
  );
}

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
    value: wellnessOverlayStyle,
    child: ColoredBox(
      color: wellnessIndigo,
      child: SafeArea(
        bottom: protectBottom,
        child: ColoredBox(
          color: canvas,
          child: ContentRail(child: child),
        ),
      ),
    ),
  );
}

class TraitIcon extends StatelessWidget {
  const TraitIcon(
    this.icon, {
    this.background = softLilac,
    this.foreground = lilac,
    super.key,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Icon(icon, color: foreground, size: 22),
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
