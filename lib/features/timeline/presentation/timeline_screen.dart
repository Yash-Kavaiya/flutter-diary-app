import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/diary_colors.dart';
import '../../../app/design/tokens.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/entry_meta.dart';
import '../../../shared/widgets/mood_face.dart';
import '../../../shared/widgets/reveal.dart';
import '../../drawing/presentation/widgets/strokes_painter.dart';
import '../../entries/data/entries_repository.dart';
import '../../entries/domain/diary_entry.dart';
import '../../entries/domain/entry_block.dart';
import '../../media/presentation/media_image.dart';
import '../../my_lesson/domain/lesson_stats.dart';
import '../domain/prompts.dart';

/// Home: a greeting, the week at a glance, today's prompt and every entry,
/// grouped by month and day.
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(timelineProvider);
    return Scaffold(
      // The empty state has its own Write button, so the FAB waits until
      // there is at least one entry.
      floatingActionButton: (entries.value?.isEmpty ?? true)
          ? null
          : FloatingActionButton.extended(
              key: const Key('new-entry'),
              onPressed: () => context.push(Routes.newEntry),
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Write'),
            ),
      body: SafeArea(
        bottom: false,
        child: entries.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _Message(
            icon: Icons.lock_outline_rounded,
            title: 'Could not open your diary',
            body: '$e',
          ),
          data: (list) => _TimelineBody(entries: list),
        ),
      ),
    );
  }
}

class _TimelineBody extends StatelessWidget {
  const _TimelineBody({required this.entries});

  final List<DiaryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final stats = LessonStats.compute(entries, today: now);
    final wroteToday = stats.recentDays.last.entries > 0;
    final months = _groupByMonth(entries);

    var revealIndex = 0;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _Header(now: now, stats: stats, wroteToday: wroteToday),
        ),
        if (entries.isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: _EmptyState())
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            sliver: SliverToBoxAdapter(child: _WeekCard(stats: stats)),
          ),
          if (!wroteToday)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.md,
                Space.page,
                0,
              ),
              sliver: SliverToBoxAdapter(child: _PromptCard(day: now)),
            ),
          for (final month in months) ...[
            SliverToBoxAdapter(child: _MonthHeader(month: month)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              sliver: SliverList.list(
                children: [
                  for (final day in month.days)
                    Reveal(
                      index: revealIndex++,
                      child: _DayGroup(day: day, today: now),
                    ),
                ],
              ),
            ),
          ],
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 112)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Header

class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.stats,
    required this.wroteToday,
  });

  final DateTime now;
  final LessonStats stats;
  final bool wroteToday;

  String get _greeting => switch (now.hour) {
    < 5 => 'Still up?',
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.xl,
        Space.page,
        Space.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, d MMMM').format(now).toUpperCase(),
                  style: text.overline.copyWith(color: scheme.primary),
                ),
                const Gap(Space.xs),
                Text(_greeting, style: text.displaySmall),
                const Gap(Space.xs),
                Text(
                  wroteToday
                      ? 'You have written today. Anything to add?'
                      : 'A few honest lines are plenty.',
                  style: text.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (stats.currentStreak > 0) _StreakBadge(days: stats.currentStreak),
        ],
      ),
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final colors = DiaryColors.of(context);
    final text = Theme.of(context).textTheme;
    return Tooltip(
      message: '$days-day streak',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        decoration: BoxDecoration(
          color: colors.streak.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: 20,
              color: colors.streak,
            ),
            const Gap(Space.xs),
            Text('$days', style: text.titleMedium),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Week at a glance

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.stats});

  final LessonStats stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final week = stats.recentDays.sublist(stats.recentDays.length - 7);
    final words = NumberFormat.decimalPattern().format(stats.totalWords);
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
                Text('Your week', style: text.titleMedium),
                const Spacer(),
                Text(
                  '${stats.entryCount} '
                  '${stats.entryCount == 1 ? 'entry' : 'entries'} · '
                  '$words words',
                  style: text.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const Gap(Space.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (i, d) in week.indexed)
                  _DayDot(day: d, isToday: i == week.length - 1),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day, required this.isToday});

  final DayMood day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    const size = 34.0;
    final Widget dot;
    if (day.mood != null) {
      dot = MoodFace(day.mood!.round().clamp(1, 5), size: size);
    } else if (day.entries > 0) {
      dot = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          size: 18,
          color: scheme.onPrimaryContainer,
        ),
      );
    } else {
      dot = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isToday ? scheme.primary : scheme.outlineVariant,
            width: isToday ? 2 : 1.5,
          ),
        ),
      );
    }
    return Column(
      children: [
        Text(
          DateFormat('E').format(day.day).substring(0, 1),
          style: text.labelMedium?.copyWith(
            color: isToday ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        const Gap(Space.sm),
        dot,
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Today's prompt

class _PromptCard extends StatefulWidget {
  const _PromptCard({required this.day});

  final DateTime day;

  @override
  State<_PromptCard> createState() => _PromptCardState();
}

class _PromptCardState extends State<_PromptCard> {
  late String _prompt = promptFor(widget.day);

  void _next() {
    final i = writingPrompts.indexOf(_prompt);
    setState(() => _prompt = writingPrompts[(i + 1) % writingPrompts.length]);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: Radii.card,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.tertiaryContainer],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        Space.xl,
        Space.lg,
        Space.sm,
        Space.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.wb_twilight_rounded,
                size: 18,
                color: scheme.onPrimaryContainer,
              ),
              const Gap(Space.sm),
              Expanded(
                child: Text(
                  "TODAY'S PROMPT",
                  style: text.overline.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Another prompt',
                onPressed: _next,
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: Space.lg),
            child: AnimatedSwitcher(
              duration: Motion.medium,
              switchInCurve: Motion.emphasized,
              child: Text(
                _prompt,
                key: ValueKey(_prompt),
                style: text.headlineSmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w400,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
          const Gap(Space.lg),
          FilledButton.icon(
            onPressed: () => context.push(Routes.newEntryWith(prompt: _prompt)),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Write about it'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Entries

class _Month {
  _Month(this.month);
  final DateTime month;
  final List<_Day> days = [];
  int get count => days.fold(0, (n, d) => n + d.entries.length);
}

class _Day {
  _Day(this.day);
  final DateTime day;
  final List<DiaryEntry> entries = [];
}

List<_Month> _groupByMonth(List<DiaryEntry> entries) {
  final months = <_Month>[];
  for (final e in entries) {
    final t = e.createdAt;
    final month = DateTime(t.year, t.month);
    final day = DateTime(t.year, t.month, t.day);
    if (months.isEmpty || months.last.month != month) {
      months.add(_Month(month));
    }
    final m = months.last;
    if (m.days.isEmpty || m.days.last.day != day) m.days.add(_Day(day));
    m.days.last.entries.add(e);
  }
  return months;
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.month});

  final _Month month;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.xl,
        Space.page,
        Space.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            DateFormat('MMMM yyyy').format(month.month),
            style: text.titleLarge,
          ),
          const Gap(Space.sm),
          Text(
            '${month.count}',
            style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({required this.day, required this.today});

  final _Day day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(day.day, today);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Text(
                  DateFormat('E').format(day.day).toUpperCase(),
                  style: text.labelSmall?.copyWith(
                    color: isToday ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: Space.xxs),
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: isToday
                      ? BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        )
                      : null,
                  child: Text(
                    '${day.day.day}',
                    style: text.titleLarge?.copyWith(
                      color: isToday ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Gap(Space.md),
          Expanded(
            child: Column(
              children: [
                for (final (i, e) in day.entries.indexed) ...[
                  if (i > 0) const Gap(Space.sm + 2),
                  _EntryCard(entry: e),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends ConsumerWidget {
  const _EntryCard({required this.entry});

  final DiaryEntry entry;

  Future<void> _showOptions(BuildContext context, WidgetRef ref) async {
    final scheme = Theme.of(context).colorScheme;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Open entry'),
              onTap: () => Navigator.pop(context, 'open'),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
              title: Text(
                'Move to trash',
                style: TextStyle(color: scheme.error),
              ),
              onTap: () => Navigator.pop(context, 'trash'),
            ),
            const Gap(Space.sm),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'open':
        context.push(Routes.editEntry(entry.id));
      case 'trash':
        await ref.read(entriesRepositoryProvider).moveToTrash(entry.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Moved to trash')));
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final snippet = entry.plainText;
    final visual = entry.blocks
        .where((b) => b is DrawingBlock || b is ImageBlock)
        .firstOrNull;
    final modes = entry.modesUsed.where((m) => m != 'text');
    return Card(
      child: InkWell(
        onTap: () => context.push(Routes.editEntry(entry.id)),
        onLongPress: () => _showOptions(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.md,
            Space.xs,
            Space.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    DateFormat.jm().format(entry.createdAt),
                    style: text.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  for (final m in modes) ...[
                    const Gap(Space.sm),
                    Icon(
                      JournalMode.of(m).icon,
                      size: 15,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                  const Spacer(),
                  if (entry.mood != null) MoodPill(entry.mood!),
                  IconButton(
                    tooltip: 'Entry options',
                    visualDensity: VisualDensity.compact,
                    iconSize: 20,
                    color: scheme.onSurfaceVariant,
                    onPressed: () => _showOptions(context, ref),
                    icon: const Icon(Icons.more_horiz_rounded),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entry.title.isNotEmpty) ...[
                      const Gap(Space.xs),
                      Text(entry.title, style: text.entryTitle),
                    ],
                    if (snippet.isNotEmpty) ...[
                      const Gap(Space.xs),
                      Text(
                        snippet,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          height: 1.5,
                          color: entry.title.isEmpty
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (visual != null) ...[
                      const Gap(Space.md),
                      switch (visual) {
                        DrawingBlock(:final drawing) => DrawingThumbnail(
                          drawing,
                          height: 140,
                        ),
                        ImageBlock(:final path) => MediaImage(
                          path,
                          height: 160,
                        ),
                        _ => const SizedBox.shrink(),
                      },
                    ],
                    if (entry.activities.isNotEmpty) ...[
                      const Gap(Space.md),
                      Wrap(
                        spacing: Space.xs + 2,
                        runSpacing: Space.xs + 2,
                        children: [
                          for (final a in entry.activities) _Tag(activity: a),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.activity});

  final String activity;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            activityIcon(activity),
            size: 13,
            color: scheme.onSurfaceVariant,
          ),
          const Gap(Space.xs),
          Text(
            activityLabel(activity),
            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty and error states

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.lg,
        Space.page,
        Space.xxl,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _NotebookArt(),
          const Gap(Space.xl),
          Text(
            'Your story starts here',
            style: text.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const Gap(Space.sm),
          Text(
            'How was today, in one line? Write it, draw it or just say it. '
            'Everything stays encrypted on this phone.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const Gap(Space.xl),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              FilledButton.icon(
                key: const Key('new-entry'),
                onPressed: () => context.push(Routes.newEntry),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Write'),
              ),
              FilledButton.tonalIcon(
                onPressed: () =>
                    context.push(Routes.newEntryWith(start: 'draw')),
                icon: const Icon(Icons.brush_outlined, size: 18),
                label: const Text('Draw'),
              ),
              FilledButton.tonalIcon(
                onPressed: () =>
                    context.push(Routes.newEntryWith(start: 'speak')),
                icon: const Icon(Icons.mic_none_rounded, size: 18),
                label: const Text('Speak'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small illustration: an open notebook page on a soft sun.
class _NotebookArt extends StatelessWidget {
  const _NotebookArt();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = DiaryColors.of(context);
    Widget line(double width) => Container(
      width: width,
      height: 6,
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: scheme.outlineVariant.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(3),
      ),
    );
    return SizedBox(
      width: 200,
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            right: 18,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    colors.mood(5).withValues(alpha: 0.55),
                    scheme.primaryContainer.withValues(alpha: 0.2),
                  ],
                ),
              ),
            ),
          ),
          Transform.rotate(
            angle: -0.08,
            child: Container(
              width: 128,
              height: 150,
              padding: const EdgeInsets.fromLTRB(18, 28, 18, 18),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(Radii.lg),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [line(70), line(92), line(84), line(56)],
              ),
            ),
          ),
          const Positioned(bottom: 6, left: 30, child: MoodFace(4, size: 44)),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40),
            const Gap(Space.md),
            Text(title, style: text.titleLarge, textAlign: TextAlign.center),
            const Gap(Space.sm),
            Text(body, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
