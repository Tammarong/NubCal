import 'package:flutter/material.dart';

import '../../../domain/models/game.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';

class XpBar extends StatelessWidget {
  const XpBar({required this.progress, this.onHero = false, super.key});

  final GameProgress progress;

  /// Uses light colors for the dark gradient background.
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final label =
        '${formatNumber(context, progress.xpInLevel)} of '
        '${formatNumber(context, progress.xpForLevel)} XP '
        'to level ${progress.level + 1}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: progress.levelFraction,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            color: onHero ? const Color(0xFFB8F3D4) : lilac,
            backgroundColor: onHero ? heroGlass : softLilac,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(color: onHero ? heroSecondary : plum, fontSize: 12),
        ),
      ],
    );
  }
}
