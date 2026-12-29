import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/calendar.dart';
import '../../../domain/models/steps.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../view_models/walking_view_model.dart';
import 'step_chart.dart';

class WalkingScreen extends ConsumerStatefulWidget {
  const WalkingScreen({super.key});

  @override
  ConsumerState<WalkingScreen> createState() => _WalkingScreenState();
}

class _WalkingScreenState extends ConsumerState<WalkingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh(request: false);
    });
  }

  Future<void> _refresh({required bool request}) =>
      ref.read(walkingViewModelProvider.notifier).refresh(request: request);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(walkingViewModelProvider);
    final count = state.todaySteps;
    final target = state.target;
    final access = state.access;
    final textTheme = Theme.of(context).textTheme;
    return WellnessScrollPage(
      heading: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WellnessHeading(
            'Walking',
            icon: Icons.directions_walk_rounded,
            iconColor: const Color(0xFFB8F3D4),
            caption: state.usesSampleSteps
                ? 'Sample activity for this preview'
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Steps today',
                  style: TextStyle(color: heroSecondary),
                ),
                Text(
                  count == null ? '—' : formatNumber(context, count.steps),
                  style: textTheme.headlineLarge?.copyWith(color: Colors.white),
                ),
                Text(
                  'Daily goal ${formatNumber(context, target)} steps',
                  style: const TextStyle(color: heroSecondary),
                ),
                const SizedBox(height: 12),
                if (count != null && target > 0)
                  LinearProgressIndicator(
                    value: (count.steps / target).clamp(0, 1),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFFB8F3D4),
                    backgroundColor: heroGlass,
                    semanticsLabel: '${count.steps} of $target steps',
                  ),
                if (count == null)
                  const Text(
                    'No step data for today.',
                    style: TextStyle(color: heroSecondary),
                  ),
                if (count?.distanceMeters != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${(count!.distanceMeters! / 1000).toStringAsFixed(2)} km recorded',
                    style: const TextStyle(color: heroSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Last 7 days',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              StepChart(
                days: weekEnding(state.today),
                steps: state.week,
                target: target,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (access == WalkingAccess.unavailable)
          const SurfaceCard(
            child: Text(
              'Walking uses the built-in Health Connect on Android 14 or later.',
            ),
          ),
        if (access == WalkingAccess.denied) ...[
          const Text(
            'Allow step access to show your activity.',
            style: TextStyle(color: plum),
          ),
          const SizedBox(height: 8),
        ],
        if (state.error != null)
          Text(
            state.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (access != WalkingAccess.unavailable)
          OutlinedButton.icon(
            onPressed: state.isRefreshing
                ? null
                : () => _refresh(request: access != WalkingAccess.allowed),
            icon: const Icon(Icons.sync_rounded),
            label: Text(
              state.isRefreshing
                  ? 'Checking…'
                  : access == WalkingAccess.allowed
                  ? 'Refresh steps'
                  : 'Connect Health Connect',
            ),
          ),
      ],
    );
  }
}
