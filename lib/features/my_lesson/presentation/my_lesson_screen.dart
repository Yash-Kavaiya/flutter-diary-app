import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_config.dart';
import '../../../app/design/diary_colors.dart';
import '../../../app/design/tokens.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/entry_meta.dart';
import '../../../shared/widgets/mood_face.dart';
import '../../../shared/widgets/reveal.dart';
import '../../entries/data/entries_repository.dart';
import '../domain/entitlement.dart';
import '../domain/lesson_stats.dart';
import 'widgets/mood_chart.dart';

/// Insights. The numbers, the mood curve and the journaling mix are free;
/// the activity insights and the weekly letter are premium. All numbers are
/// computed on the phone. The Gemini-written letter needs the Firebase
/// backend, which is a later phase.
class MyLessonScreen extends ConsumerWidget {
  const MyLessonScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(entitlementProvider);
    final entries = ref.watch(timelineProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: entries.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (list) {
            final stats = LessonStats.compute(list);
            final sections = <Widget>[
              _StatGrid(stats: stats),
              _MoodTrendCard(stats: stats),
              if (stats.modeCounts.isNotEmpty) _ModesCard(stats: stats),
              if (!premium) ...[
                const _Paywall(),
                const _LockedPreview(),
              ] else ...[
                const _SectionTitle('What lifts your mood'),
                if (stats.correlations.isEmpty)
                  const _NotYetCard()
                else
                  for (final c in stats.correlations)
                    _CorrelationCard(correlation: c),
                const _LetterCard(),
              ],
            ];
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                0,
                Space.page,
                Space.xxxl,
              ),
              children: [
                _Header(premium: premium),
                for (final (i, s) in sections.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.md),
                    child: Reveal(index: i, child: s),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.premium});

  final bool premium;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'INSIGHTS',
                style: text.overline.copyWith(color: scheme.primary),
              ),
              const Spacer(),
              if (premium)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.sm + 2,
                    vertical: Space.xs,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.workspace_premium_rounded,
                        size: 14,
                        color: scheme.onTertiaryContainer,
                      ),
                      const Gap(Space.xs),
                      Text(
                        'Premium',
                        style: text.labelMedium?.copyWith(
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const Gap(Space.xs),
          Text(AppConfig.premiumName, style: text.displaySmall),
          const Gap(Space.xs),
          Text(
            'What your entries are quietly teaching you.',
            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

// ---------------------------------------------------------------------------
// Numbers

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.stats});

  final LessonStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = DiaryColors.of(context);
    final mood = stats.averageMood;
    final tiles = [
      _StatTile(
        icon: Icons.edit_note_rounded,
        tint: scheme.primary,
        value: '${stats.entryCount}',
        label: stats.entryCount == 1 ? 'Entry' : 'Entries',
      ),
      _StatTile(
        icon: Icons.local_fire_department_rounded,
        tint: colors.streak,
        value: '${stats.currentStreak}',
        label: 'Day streak',
      ),
      _StatTile(
        icon: Icons.calendar_month_rounded,
        tint: scheme.tertiary,
        value: '${stats.activeDays}',
        label: 'Days written',
      ),
      _StatTile(
        leading: mood == null
            ? null
            : MoodFace(mood.round().clamp(1, 5), size: 32),
        icon: Icons.sentiment_neutral_rounded,
        tint: scheme.secondary,
        value: mood == null ? '–' : mood.toStringAsFixed(1),
        label: 'Average mood',
      ),
    ];
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: tiles[0]),
            const Gap(Space.md),
            Expanded(child: tiles[1]),
          ],
        ),
        const Gap(Space.md),
        Row(
          children: [
            Expanded(child: tiles[2]),
            const Gap(Space.md),
            Expanded(child: tiles[3]),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
    this.leading,
  });

  final IconData icon;
  final Color tint;
  final String value;
  final String label;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            leading ??
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: tint),
                ),
            const Gap(Space.md),
            Text(value, style: text.headlineMedium),
            Text(
              label,
              style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mood trend

class _MoodTrendCard extends StatelessWidget {
  const _MoodTrendCard({required this.stats});

  final LessonStats stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final checkIns = stats.recentDays.where((d) => d.mood != null).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.lg,
          Space.lg,
          Space.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Mood, last two weeks', style: text.titleMedium),
                const Spacer(),
                Text(
                  '$checkIns check-ins',
                  style: text.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const Gap(Space.lg),
            if (checkIns == 0)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Text(
                  'Pick a face when you write and your mood curve appears '
                  'here.',
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              MoodChart(days: stats.recentDays),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Journaling mix

class _ModesCard extends StatelessWidget {
  const _ModesCard({required this.stats});

  final LessonStats stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final colors = DiaryColors.of(context);
    final palette = {
      'text': scheme.primary,
      'drawing': colors.mood(1),
      'image': colors.mood(4),
      'voice': colors.mood(3),
    };
    final modes = [
      for (final m in JournalMode.all)
        if ((stats.modeCounts[m.key] ?? 0) > 0) m,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How you journal', style: text.titleMedium),
            const Gap(Space.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    for (final (i, m) in modes.indexed) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        flex: stats.modeCounts[m.key]!,
                        child: ColoredBox(color: palette[m.key]!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Gap(Space.md),
            Wrap(
              spacing: Space.lg,
              runSpacing: Space.sm,
              children: [
                for (final m in modes)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(m.icon, size: 16, color: palette[m.key]),
                      const Gap(Space.xs),
                      Text(m.label, style: text.labelLarge),
                      const Gap(Space.xs),
                      Text(
                        '${stats.modeCounts[m.key]}',
                        style: text.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Premium insights

class _CorrelationCard extends StatelessWidget {
  const _CorrelationCard({required this.correlation});

  final ActivityCorrelation correlation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final c = correlation;
    final lifts = c.gap > 0;
    final name = activityLabel(c.activity);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: lifts
                        ? scheme.tertiaryContainer
                        : scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(Radii.md),
                  ),
                  child: Icon(
                    activityIcon(c.activity),
                    color: lifts
                        ? scheme.onTertiaryContainer
                        : scheme.onSecondaryContainer,
                  ),
                ),
                const Gap(Space.md),
                Expanded(
                  child: Text(
                    lifts
                        ? '$name tends to lift your mood'
                        : 'Days with ${c.activity} feel heavier',
                    style: text.titleMedium,
                  ),
                ),
                Icon(
                  lifts
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: lifts ? scheme.tertiary : scheme.secondary,
                ),
              ],
            ),
            const Gap(Space.lg),
            _CompareBar(label: 'With', value: c.moodWith),
            const Gap(Space.sm),
            _CompareBar(label: 'Without', value: c.moodWithout),
            const Gap(Space.md),
            Text(
              'Average mood on ${c.daysWith} days with $name and '
              '${c.daysWithout} days without.',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompareBar extends StatelessWidget {
  const _CompareBar({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final mood = value.round().clamp(1, 5);
    final color = DiaryColors.of(context).mood(mood);
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: value / 5),
                  duration: Motion.long,
                  curve: Motion.emphasized,
                  builder: (context, f, _) => Container(
                    height: 10,
                    width: box.maxWidth * f,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(Space.sm),
        MoodFace(mood, size: 20),
        const Gap(Space.xs),
        SizedBox(
          width: 28,
          child: Text(value.toStringAsFixed(1), style: text.labelLarge),
        ),
      ],
    );
  }
}

class _NotYetCard extends StatelessWidget {
  const _NotYetCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.hourglass_top_rounded, color: scheme.primary),
            const Gap(Space.md),
            Expanded(
              child: Text(
                'Keep checking in. A pattern shows up once an activity has '
                'at least ${LessonStats.minDaysPerGroup} days with it and '
                '${LessonStats.minDaysPerGroup} days without.',
                style: text.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final sunday = DateTime.now().add(
      Duration(days: (DateTime.sunday - DateTime.now().weekday) % 7),
    );
    return Card(
      color: scheme.tertiaryContainer.withValues(alpha: 0.6),
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.mark_email_unread_outlined,
                  color: scheme.onTertiaryContainer,
                ),
                const Gap(Space.sm),
                Text(
                  'YOUR WEEKLY LETTER',
                  style: text.overline.copyWith(
                    color: scheme.onTertiaryContainer,
                  ),
                ),
              ],
            ),
            const Gap(Space.md),
            Text(
              'Dear you,',
              style: text.titleLarge?.copyWith(
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
                color: scheme.onTertiaryContainer,
              ),
            ),
            const Gap(Space.sm),
            Text(
              'Every Sunday evening, a short letter about your week: the mood '
              'curve, the theme that kept returning and one lesson in your '
              'own words.',
              style: text.bodyMedium?.copyWith(
                height: 1.5,
                color: scheme.onTertiaryContainer,
              ),
            ),
            const Gap(Space.md),
            Text(
              'Arrives once the AI backend is connected · next Sunday is '
              '${DateFormat('d MMM').format(sunday)}',
              style: text.labelMedium?.copyWith(
                color: scheme.onTertiaryContainer.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paywall

class _Paywall extends StatelessWidget {
  const _Paywall();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final on = scheme.onPrimary;
    Widget feature(IconData icon, String label) => Padding(
      padding: const EdgeInsets.only(top: Space.sm + 2),
      child: Row(
        children: [
          Icon(icon, size: 20, color: on),
          const Gap(Space.md),
          Expanded(
            child: Text(label, style: text.bodyMedium?.copyWith(color: on)),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(Space.xl),
      decoration: BoxDecoration(
        borderRadius: Radii.card,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.7)!,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.workspace_premium_rounded, color: on, size: 32),
          const Gap(Space.md),
          Text(
            'Unlock ${AppConfig.premiumName}',
            style: text.headlineSmall?.copyWith(color: on),
          ),
          const Gap(Space.xs),
          Text(
            'Turn your entries into lessons.',
            style: text.bodyLarge?.copyWith(color: on.withValues(alpha: 0.85)),
          ),
          const Gap(Space.sm),
          feature(
            Icons.trending_up_rounded,
            'See which activities lift your mood',
          ),
          feature(
            Icons.mark_email_unread_outlined,
            'A weekly letter about your week',
          ),
          feature(
            Icons.calendar_view_month_rounded,
            'Monthly and yearly reports',
          ),
          const Gap(Space.xl),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.sm + 2,
            ),
            decoration: BoxDecoration(
              color: on.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'Subscriptions arrive with the billing update',
              style: text.labelLarge?.copyWith(color: on),
            ),
          ),
        ],
      ),
    );
  }
}

/// A blurred sample insight, so the locked content has a shape.
class _LockedPreview extends StatelessWidget {
  const _LockedPreview();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: const _CorrelationCard(
              correlation: ActivityCorrelation(
                activity: 'exercise',
                moodWith: 4.2,
                moodWithout: 3.1,
                daysWith: 9,
                daysWithout: 12,
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(Space.md),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.lock_rounded, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
