import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const lilac = Color(0xFF7045BD);
const softLilac = Color(0xFFF0E7FD);
const canvas = Color(0xFFF7F5FA);
const ink = Color(0xFF1D1824);
const plum = Color(0xFF62586D);
const line = Color(0xFFECE5F1);
const leaf = Color(0xFF397A60);
const softLeaf = Color(0xFFE8F5ED);
const nightDock = Color(0xFF242033);
const wellnessIndigo = Color(0xFF342363);
const wellnessBlue = Color(0xFF4658A9);
const wellnessGradient = LinearGradient(
  colors: [wellnessIndigo, Color(0xFF47409D), wellnessBlue],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);
const heroSecondary = Color(0xFFF0E8FF);
const heroGlass = Color(0x26FFFFFF);
const wellnessOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: canvas,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData nubCalTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: lilac).copyWith(
      primary: lilac,
      primaryContainer: softLilac,
      onPrimaryContainer: ink,
      onSurface: ink,
      onSurfaceVariant: plum,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: wellnessIndigo,
      scrolledUnderElevation: 0,
      foregroundColor: Colors.white,
      systemOverlayStyle: wellnessOverlayStyle,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: canvas,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: nightDock,
      indicatorColor: const Color(0xFFDAC7FF),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? nightDock
              : const Color(0xFFE2D9F5),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          color: states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFFE2D9F5),
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
      height: 72,
      elevation: 0,
    ),
    dividerColor: line,
  );
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.7,
          ),
          headlineMedium: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.1,
          ),
          titleLarge: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -.35,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        )
        .apply(bodyColor: ink, displayColor: ink),
  );
}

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
