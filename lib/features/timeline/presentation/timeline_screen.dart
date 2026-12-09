import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_config.dart';
import '../../../app/router.dart';
import '../../drawing/presentation/widgets/strokes_painter.dart';
import '../../entries/data/entries_repository.dart';
import '../../entries/domain/diary_entry.dart';
import '../../entries/domain/entry_block.dart';
import '../../media/presentation/media_image.dart';

/// Home: every entry, newest first, with text snippets and thumbnails.
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(timelineProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: AppConfig.premiumName,
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => context.push(Routes.myLesson),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-entry'),
        onPressed: () => context.push(Routes.newEntry),
        icon: const Icon(Icons.add),
        label: const Text('New entry'),
      ),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not open your diary.\n$e')),
        data: (list) => list.isEmpty
            ? const _EmptyState()
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) => _EntryCard(entry: list[i]),
              ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_stories_outlined, size: 56),
            const SizedBox(height: 12),
            Text(
              'How was today, in one line?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Write, draw, add a photo or just speak. '
              'Everything stays encrypted on this phone.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryCard extends ConsumerWidget {
  const _EntryCard({required this.entry});

  final DiaryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final snippet = entry.plainText;
    final visual = entry.blocks
        .where((b) => b is DrawingBlock || b is ImageBlock)
        .firstOrNull;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.editEntry(entry.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    DateFormat('EEE, d MMM · h:mm a').format(entry.createdAt),
                    style: textTheme.labelMedium,
                  ),
                  const Spacer(),
                  if (entry.mood != null)
                    Text(
                      Mood.face(entry.mood!),
                      style: const TextStyle(fontSize: 20),
                    ),
                  PopupMenuButton<String>(
                    onSelected: (_) => ref
                        .read(entriesRepositoryProvider)
                        .moveToTrash(entry.id),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'trash',
                        child: Text('Move to trash'),
                      ),
                    ],
                  ),
                ],
              ),
              if (entry.title.isNotEmpty)
                Text(entry.title, style: textTheme.titleMedium),
              if (snippet.isNotEmpty)
                Text(snippet, maxLines: 3, overflow: TextOverflow.ellipsis),
              if (visual != null) ...[
                const SizedBox(height: 8),
                switch (visual) {
                  DrawingBlock(:final drawing) => DrawingThumbnail(
                    drawing,
                    height: 120,
                  ),
                  ImageBlock(:final path) => MediaImage(path, height: 120),
                  _ => const SizedBox.shrink(),
                },
              ],
              if (entry.modesUsed.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final m in entry.modesUsed)
                      Icon(_modeIcon(m), size: 16),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  IconData _modeIcon(String mode) => switch (mode) {
    'drawing' => Icons.brush_outlined,
    'image' => Icons.photo_outlined,
    'voice' => Icons.mic_none,
    _ => Icons.notes,
  };
}
