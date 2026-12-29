import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/game.dart';
import '../../core/format.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/globe.dart';
import '../../core/widgets/wellness.dart';
import '../view_models/progress_view_model.dart';
import 'medal_view.dart';
import 'plant_scene.dart';
import 'progress_labels.dart';
import 'xp_bar.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(progressViewModelProvider.notifier).syncSteps();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(progressViewModelProvider);
    final progress = state.progress.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Progress'),
        backgroundColor: skyTop,
        foregroundColor: Colors.white,
        titleTextStyle: Theme.of(
          context,
        ).appBarTheme.titleTextStyle?.copyWith(color: Colors.white),
        systemOverlayStyle: lightStatusBar,
      ),
      body: WellnessSafeArea(
        protectBottom: true,
        child: progress != null
            ? _ProgressPage(
                progress: progress,
                usesSampleSteps: state.usesSampleSteps,
              )
            : Center(
                child: state.progress.hasError
                    ? FilledButton.tonalIcon(
                        onPressed: ref
                            .read(progressViewModelProvider.notifier)
                            .retry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry loading progress'),
                      )
                    : const CircularProgressIndicator(),
              ),
      ),
    );
  }
}

class _ProgressPage extends StatelessWidget {
  const _ProgressPage({required this.progress, required this.usesSampleSteps});

  final GameProgress progress;
  final bool usesSampleSteps;

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    return WellnessScrollPage(
      heading: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Align(
              child: Globe(
                ratio: progress.levelFraction,
                child: PlantScene(progress: progress),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Level ${progress.level} · ${progress.stage.label}',
              textAlign: TextAlign.center,
              style: titles.headlineMedium?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 12),
            XpBar(progress: progress, onHero: true),
            if (usesSampleSteps) ...[
              const SizedBox(height: 6),
              const Text(
                'Includes sample steps for this preview',
                style: TextStyle(color: skyText, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      children: [
        _StreakCard(progress: progress),
        const SizedBox(height: 20),
        Text('Today’s quests', style: titles.titleLarge),
        const SizedBox(height: 10),
        for (final quest in progress.quests)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _QuestCard(quest: quest),
          ),
        const SizedBox(height: 12),
        Text('Medals', style: titles.titleLarge),
        const SizedBox(height: 3),
        Text(
          '${progress.earnedCount} of ${progress.achievements.length} earned',
          style: const TextStyle(color: slate),
        ),
        const SizedBox(height: 10),
        _MedalGrid(achievements: progress.achievements),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.progress});

  final GameProgress progress;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        const TraitIcon(Icons.local_fire_department_rounded),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                streakLabel(progress),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                progress.streak > 0 && !progress.loggedToday
                    ? 'Log a meal today to add a day.'
                    : 'Each day with a meal lights a lamp around your plant.',
                style: const TextStyle(color: slate),
              ),
              if (progress.bestStreak > progress.streak)
                Text(
                  'Longest: ${progress.bestStreak} days',
                  style: const TextStyle(color: slate),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest});

  final Quest quest;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          TraitIcon(
            quest.isDone ? Icons.check_rounded : questIcon(quest.kind),
            background: quest.isDone ? ink : Colors.white,
            foreground: quest.isDone ? Colors.white : accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  questTitle(quest.kind),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${formatNumber(context, quest.current)} of '
                  '${formatNumber(context, quest.goal)} · '
                  '${questRule(quest.kind)}',
                  style: const TextStyle(color: slate),
                ),
                const SizedBox(height: 7),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: quest.fraction,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    color: quest.isDone
                        ? const Color(0xFF0FB880)
                        : const Color(0xFF4A9FE8),
                    backgroundColor: hairline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '+${quest.xp} XP',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: quest.xp > 0 ? leaf : slate,
            ),
          ),
        ],
      ),
    ),
  );
}

class _MedalGrid extends StatelessWidget {
  const _MedalGrid({required this.achievements});

  final List<Achievement> achievements;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 10.0;
      // Larger text needs wider tiles.
      final wanted = MediaQuery.textScalerOf(context).scale(150);
      final columns = (constraints.maxWidth / wanted).floor().clamp(1, 4);
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final item in achievements)
            SizedBox(
              width: width,
              child: _MedalTile(achievement: item),
            ),
        ],
      );
    },
  );
}

class _MedalTile extends StatelessWidget {
  const _MedalTile({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final kind = achievement.kind;
    return MergeSemantics(
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        child: Column(
          children: [
            MedalView(kind: kind, earned: achievement.isEarned),
            const SizedBox(height: 8),
            Text(
              kind.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              kind.description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: slate, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              achievement.isEarned
                  ? 'Earned'
                  : '${formatNumber(context, achievement.current)} of '
                        '${formatNumber(context, kind.goal)}',
              style: TextStyle(
                color: achievement.isEarned ? leaf : slate,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
