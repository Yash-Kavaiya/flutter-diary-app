import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_config.dart';
import '../../entries/data/entries_repository.dart';
import '../../entries/domain/diary_entry.dart';
import '../domain/entitlement.dart';
import '../domain/lesson_stats.dart';

/// Premium insights. This first version shows the numbers computed on the
/// phone. The Gemini-written weekly letter needs the Firebase backend, which
/// is a later phase.
class MyLessonScreen extends ConsumerWidget {
  const MyLessonScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(entitlementProvider);
    final entries = ref.watch(timelineProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppConfig.premiumName)),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          final stats = LessonStats.compute(list);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StatRow(stats: stats),
              const SizedBox(height: 16),
              if (!premium)
                const _Paywall()
              else ...[
                _Section(
                  title: 'Mood and activities',
                  child: stats.correlations.isEmpty
                      ? Text(
                          'Keep checking in. Patterns appear once an activity '
                          'has at least ${LessonStats.minDaysPerGroup} days with '
                          'it and ${LessonStats.minDaysPerGroup} days without.',
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final c in stats.correlations)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text('• ${c.describe()}'),
                              ),
                          ],
                        ),
                ),
                _Section(
                  title: 'How you journal',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in stats.modeCounts.entries)
                        Chip(label: Text('${e.key}: ${e.value}')),
                    ],
                  ),
                ),
                const _Section(
                  title: 'Weekly letter',
                  child: Text(
                    'Every Sunday evening, a short letter about your week: '
                    'the mood curve, the top theme and one lesson in your own '
                    'words. Coming once the AI backend is connected.',
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.stats});
  final LessonStats stats;

  @override
  Widget build(BuildContext context) {
    final mood = stats.averageMood;
    return Row(
      children: [
        _Stat(label: 'Entries', value: '${stats.entryCount}'),
        _Stat(label: 'Day streak', value: '${stats.currentStreak}'),
        _Stat(
          label: 'Avg mood',
          value: mood == null ? '–' : Mood.face(mood.round().clamp(1, 5)),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Text(value, style: Theme.of(context).textTheme.headlineSmall),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _Paywall extends StatelessWidget {
  const _Paywall();

  @override
  Widget build(BuildContext context) {
    return const _Section(
      title: 'Unlock ${AppConfig.premiumName}',
      child: Text(
        'See which activities lift your mood, get a weekly letter about your '
        'week, and monthly and yearly reports. Subscriptions arrive with the '
        'billing phase.',
      ),
    );
  }
}
