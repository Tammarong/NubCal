import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/dashed.dart';
import '../../core/widgets/globe.dart';
import '../../core/widgets/wellness.dart';
import 'profile_screen.dart';

/// First run: two welcome pages, then the profile form.
class WelcomeFlow extends StatefulWidget {
  const WelcomeFlow({super.key});

  @override
  State<WelcomeFlow> createState() => _WelcomeFlowState();
}

class _WelcomeFlowState extends State<WelcomeFlow> {
  int _step = 0;

  void _next() => setState(() => _step++);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) setState(() => _step--);
    },
    child: AnimatedSwitcher(
      duration: motion(context, 350),
      child: switch (_step) {
        0 => _WelcomePage(onNext: _next),
        1 => _GoalPage(onNext: _next),
        _ => const WellnessSafeArea(
          protectBottom: true,
          child: ProfileScreen(),
        ),
      },
    ),
  );
}

/// Fills the screen, or scrolls when large text needs more room.
class _FullPage extends StatelessWidget {
  const _FullPage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ContentRail(
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    ),
  );
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});

  final VoidCallback onNext;

  static const _rows = [
    (
      -46.0,
      [
        ('Healthy habits', true),
        ('🍏', false),
        ('Track meals mindfully', false),
      ],
    ),
    (
      8.0,
      [('Build healthy habits', false), ('🥦', false), ('Move more', true)],
    ),
    (
      -34.0,
      [('Good nutrition', true), ('🥗', false), ('Walk every day', false)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(
      context,
    ).textTheme.headlineMedium?.copyWith(fontSize: 46, height: 1);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkStatusBar,
      child: _FullPage(
        children: [
          const Spacer(flex: 3),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text.rich(
              TextSpan(
                text: 'Let’s make\n',
                children: [
                  TextSpan(
                    text: 'your days\n',
                    style: title?.copyWith(
                      fontFamily: serif,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w400,
                      fontSize: 48,
                    ),
                  ),
                  const TextSpan(text: 'healthier'),
                ],
              ),
              textAlign: TextAlign.center,
              style: title,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'No rushing. One day at a time.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const Spacer(flex: 2),
          const SizedBox(height: 28),
          ExcludeSemantics(
            child: Column(
              children: [
                for (final (offset, pills) in _rows)
                  _PillRow(offset: offset, pills: pills),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Spacer(flex: 2),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            child: FilledButton(
              onPressed: onNext,
              child: const Text('Get Started'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of pills that runs off both edges of the screen.
class _PillRow extends StatelessWidget {
  const _PillRow({required this.offset, required this.pills});

  final double offset;
  final List<(String, bool)> pills;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    physics: const NeverScrollableScrollPhysics(),
    child: Transform.translate(
      offset: Offset(offset, 0),
      child: Row(
        children: [
          for (final (label, highlighted) in pills)
            Container(
              margin: const EdgeInsets.fromLTRB(5, 0, 5, 12),
              decoration: ShapeDecoration(
                color: highlighted ? aqua : Colors.white,
                shape: const StadiumBorder(),
              ),
              padding: EdgeInsets.all(highlighted ? 3 : 0),
              child: Container(
                constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
                padding: EdgeInsets.symmetric(
                  horizontal: label.length > 4 ? 20 : 0,
                  vertical: 12,
                ),
                decoration: const ShapeDecoration(
                  shape: DashedStadiumBorder(
                    side: BorderSide(color: ink, width: 1.2),
                  ),
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(label, style: serifText.copyWith(fontSize: 18)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _GoalPage extends StatelessWidget {
  const _GoalPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: lightStatusBar.copyWith(systemNavigationBarColor: skyEnd),
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: fullSkyGradient),
      child: _FullPage(
        children: [
          const SizedBox(height: 48),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Get closer to your goal with NubCal!',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(color: Colors.white),
            ),
          ),
          const Spacer(),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Semantics(
              image: true,
              label: 'Illustration of a path from today to your goal',
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: motion(context, 1200),
                curve: Curves.easeInOutCubic,
                builder: (context, value, _) => CustomPaint(
                  size: const Size(double.infinity, 210),
                  painter: _GoalPainter(
                    value,
                    MediaQuery.textScalerOf(context),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          for (final (icon, text) in const [
            (Icons.restaurant_rounded, 'Log meals by photo or text.'),
            (Icons.directions_walk_rounded, 'Follow your steps each day.'),
            (Icons.eco_rounded, 'Grow a plant with your habits.'),
          ])
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 20, 14),
              child: Row(
                children: [
                  DashedCircle(
                    size: 44,
                    color: Colors.white,
                    child: Icon(icon, size: 20, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      text,
                      style: serifText.copyWith(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            child: FilledButton(
              onPressed: onNext,
              child: const Text('Start Your Journey'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A widening green path from today to the goal. It is a picture, not data.
class _GoalPainter extends CustomPainter {
  const _GoalPainter(this.progress, this.textScaler);

  final double progress;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - 8;
    Path band(double low, double high) => Path()
      ..moveTo(0, base)
      ..cubicTo(
        size.width * .45,
        base - 6,
        size.width * .8,
        base - high * .45,
        size.width,
        base - high,
      )
      ..lineTo(size.width, base - low)
      ..cubicTo(
        size.width * .8,
        base - low * .4,
        size.width * .45,
        base,
        0,
        base,
      )
      ..close();
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height))
      ..save()
      ..clipPath(band(96, 146));
    final stripe = Paint()
      ..color = const Color(0x59FFFFFF)
      ..strokeWidth = 4;
    for (var x = 0.0; x < size.width + size.height; x += 11) {
      canvas.drawLine(Offset(x, 0), Offset(x - 80, size.height), stripe);
    }
    canvas
      ..restore()
      ..drawPath(
        band(38, 98),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFA9F7DC), Color(0xFF05EFA0)],
          ).createShader(Offset.zero & size),
      )
      ..restore()
      ..drawLine(
        Offset(0, base),
        Offset(size.width, base),
        Paint()
          ..color = const Color(0x99FFFFFF)
          ..strokeWidth = 1.5,
      );
    _marker(canvas, size, size.width * .42, base - 58, 'You are here!');
    _marker(canvas, size, size.width - 24, 34, 'Your goal', color: mint);
  }

  void _marker(
    Canvas canvas,
    Size size,
    double x,
    double y,
    String text, {
    Color color = Colors.white,
  }) {
    drawDashed(
      canvas,
      Path()
        ..moveTo(x, y)
        ..lineTo(x, size.height - 8),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas
      ..drawCircle(Offset(x, y), 7, Paint()..color = const Color(0x8CFFFFFF))
      ..drawCircle(Offset(x, y), 3, Paint()..color = color);
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: sans,
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(maxWidth: size.width);
    label.paint(
      canvas,
      Offset(
        (x - label.width / 2).clamp(0, size.width - label.width),
        y - 12 - label.height,
      ),
    );
    label.dispose();
  }

  @override
  bool shouldRepaint(_GoalPainter old) =>
      old.progress != progress || old.textScaler != textScaler;
}
