import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application.dart';
import '../domain/models.dart';
import '../domain/ports.dart';
import 'dashboard.dart';
import 'theme.dart';

class WalkingScreen extends ConsumerStatefulWidget {
  const WalkingScreen({required this.profile, super.key});

  final Profile profile;

  @override
  ConsumerState<WalkingScreen> createState() => _WalkingScreenState();
}

class _WalkingScreenState extends ConsumerState<WalkingScreen> {
  WalkingAccess? _access;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh(request: false);
    });
  }

  Future<void> _refresh({required bool request}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final today = dayOnly(DateTime.now());
    final source = ref.read(stepsSourceProvider);
    final repo = ref.read(repositoryProvider);
    try {
      final access = await source.access(request: request);
      if (!mounted) return;
      setState(() => _access = access);
      if (access == WalkingAccess.allowed) {
        // Preview steps are kept out of a personal log.
        if (!source.usesFixtures) {
          final values = await source.readDays(weekEnding(today));
          await repo.saveSteps(values);
        }
        if (mounted) ref.invalidate(stepHistoryProvider(dayKey(today)));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not refresh steps. Try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    final fixture = ref.watch(stepsSourceProvider).usesFixtures;
    final saved = ref.watch(stepHistoryProvider(dayKey(today)));
    final steps = saved.asData?.value ?? {};
    final count = steps[dayKey(today)];
    final target = widget.profile.stepTarget;
    final textTheme = Theme.of(context).textTheme;
    return WellnessScrollPage(
      heading: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WellnessHeading(
            'Walking',
            icon: Icons.directions_walk_rounded,
            iconColor: const Color(0xFFB8F3D4),
            caption: fixture ? 'Sample activity for this preview' : null,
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
              _StepChart(days: weekEnding(today), steps: steps, target: target),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_access == WalkingAccess.unavailable)
          const SurfaceCard(
            child: Text(
              'Walking uses the built-in Health Connect on Android 14 or later.',
            ),
          ),
        if (_access == WalkingAccess.denied) ...[
          const Text(
            'Allow step access to show your activity.',
            style: TextStyle(color: plum),
          ),
          const SizedBox(height: 8),
        ],
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_access != WalkingAccess.unavailable)
          OutlinedButton.icon(
            onPressed: _loading
                ? null
                : () => _refresh(request: _access != WalkingAccess.allowed),
            icon: const Icon(Icons.sync_rounded),
            label: Text(
              _loading
                  ? 'Checking…'
                  : _access == WalkingAccess.allowed
                  ? 'Refresh steps'
                  : 'Connect Health Connect',
            ),
          ),
      ],
    );
  }
}

class _StepChart extends StatelessWidget {
  const _StepChart({
    required this.days,
    required this.steps,
    required this.target,
  });

  final List<DateTime> days;
  final Map<String, StepCount> steps;
  final int target;

  @override
  Widget build(BuildContext context) {
    final locales = MaterialLocalizations.of(context);
    final max = steps.values.fold(
      target,
      (value, day) => day.steps > value ? day.steps : value,
    );
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Tooltip(
              message:
                  '${locales.formatShortDate(day)} · ${steps[dayKey(day)]?.steps ?? 'No data'}',
              child: Column(
                children: [
                  SizedBox(
                    height: 94,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        widthFactor: .62,
                        child: Container(
                          height:
                              5 + 85 * (steps[dayKey(day)]?.steps ?? 0) / max,
                          decoration: BoxDecoration(
                            color: steps.containsKey(dayKey(day))
                                ? lilac
                                : softLilac,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    locales.narrowWeekdays[day.weekday % 7],
                    style: const TextStyle(color: plum),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
