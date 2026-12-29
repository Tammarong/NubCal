import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/calendar.dart';
import '../../../domain/models/steps.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/globe.dart';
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
    final number = Theme.of(
      context,
    ).textTheme.headlineLarge?.copyWith(color: Colors.white);
    const caption = TextStyle(color: skyText, fontSize: 15);
    return WellnessScrollPage(
      heading: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WellnessHeading(
            'Walking',
            caption: state.usesSampleSteps
                ? 'Sample activity for this preview'
                : 'Your steps today',
          ),
          Align(
            child: Globe(
              ratio: count == null || target <= 0 ? 0 : count.steps / target,
              child: Semantics(
                label: count == null
                    ? 'No step data for today.'
                    : '${count.steps} of $target steps',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.all(38),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.directions_walk_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          count == null
                              ? 'No step data\nfor today'
                              : target > 0 && count.steps >= target
                              ? 'Daily goal\nreached'
                              : 'Keep going\ntoday',
                          textAlign: TextAlign.center,
                          style: serifText.copyWith(
                            color: Colors.white,
                            fontSize: 18,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (count == null)
                          Text('—', style: number)
                        else
                          CountUp(
                            value: count.steps,
                            format: (value) => formatNumber(context, value),
                            style: number,
                          ),
                        const SizedBox(height: 6),
                        Text(
                          'of ${formatNumber(context, target)} steps',
                          style: caption,
                        ),
                        if (count?.distanceMeters case final meters?)
                          Text(
                            '${(meters / 1000).toStringAsFixed(2)} km recorded',
                            style: caption,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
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
            style: TextStyle(color: slate),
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
