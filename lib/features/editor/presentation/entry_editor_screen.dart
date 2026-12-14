import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/tokens.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../drawing/domain/stroke.dart';
import '../../drawing/presentation/widgets/strokes_painter.dart';
import '../../entries/data/entries_repository.dart';
import '../../entries/domain/entry_block.dart';
import '../../media/data/media_store.dart';
import '../../media/presentation/media_image.dart';
import '../../voice/data/speech_service.dart';
import '../../voice/data/tts_service.dart';
import 'widgets/mood_picker.dart';

/// One editor for every mode: type, draw, add photos, dictate, listen.
class EntryEditorScreen extends ConsumerStatefulWidget {
  const EntryEditorScreen({
    super.key,
    this.entryId,
    this.prompt,
    this.startMode,
  });

  final String? entryId;

  /// A writing prompt to start from. It becomes the entry's title.
  final String? prompt;

  /// Open straight into a mode: 'draw', 'speak' or 'photo'.
  final String? startMode;

  @override
  ConsumerState<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

/// An item in the editor: either editable text or a fixed block.
sealed class _Item {}

class _TextItem extends _Item {
  _TextItem({String text = '', this.isTranscript = false, this.localeId})
    : controller = TextEditingController(text: text);
  final TextEditingController controller;
  final bool isTranscript;
  final String? localeId;
}

class _FixedItem extends _Item {
  _FixedItem(this.block);
  final EntryBlock block;
}

class _EntryEditorScreenState extends ConsumerState<EntryEditorScreen> {
  final _title = TextEditingController();
  final List<_Item> _items = [_TextItem()];
  int? _mood;
  Set<String> _activities = {};
  String? _entryId;
  bool _loading = false;
  bool _saving = false;
  _TextItem? _dictating;
  DateTime _createdAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _entryId = widget.entryId;
    if (_entryId != null) _load(_entryId!);
    if (widget.prompt != null) _title.text = widget.prompt!;
    final start = widget.startMode;
    if (start != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        switch (start) {
          case 'draw':
            _addDrawing();
          case 'speak':
            _toggleDictation();
          case 'photo':
            _addImages();
        }
      });
    }
  }

  Future<void> _load(String id) async {
    setState(() => _loading = true);
    final entry = await ref.read(entriesRepositoryProvider).getEntry(id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (entry == null) return;
      _title.text = entry.title;
      _createdAt = entry.createdAt;
      _mood = entry.mood;
      _activities = entry.activities.toSet();
      _items
        ..clear()
        ..addAll([
          for (final b in entry.blocks)
            switch (b) {
              TextBlock(:final text) => _TextItem(text: text),
              TranscriptBlock(:final text, :final localeId) => _TextItem(
                text: text,
                isTranscript: true,
                localeId: localeId,
              ),
              _ => _FixedItem(b),
            },
        ]);
      if (_items.isEmpty) _items.add(_TextItem());
    });
  }

  @override
  void dispose() {
    _title.dispose();
    for (final item in _items) {
      if (item is _TextItem) item.controller.dispose();
    }
    super.dispose();
  }

  List<EntryBlock> _blocks() => [
    for (final item in _items)
      switch (item) {
        _TextItem(:final controller, isTranscript: true, :final localeId)
            when controller.text.trim().isNotEmpty =>
          TranscriptBlock(text: controller.text.trim(), localeId: localeId),
        _TextItem(:final controller, isTranscript: false)
            when controller.text.trim().isNotEmpty =>
          TextBlock(controller.text.trim()),
        _FixedItem(:final block) => block,
        _ => null,
      },
  ].nonNulls.toList();

  String _plainText() => _items
      .whereType<_TextItem>()
      .map((i) => i.controller.text.trim())
      .where((t) => t.isNotEmpty)
      .join('. ');

  Future<void> _save() async {
    final blocks = _blocks();
    if (blocks.isEmpty && _mood == null && _title.text.trim().isEmpty) {
      context.pop();
      return;
    }
    setState(() => _saving = true);
    await _stopDictation();
    _entryId = await ref
        .read(entriesRepositoryProvider)
        .saveEntry(
          id: _entryId,
          title: _title.text.trim(),
          blocks: blocks,
          mood: _mood,
          activities: _activities.toList()..sort(),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    context.pop();
  }

  Future<void> _addDrawing() async {
    final drawing = await context.push<Drawing>(Routes.drawing);
    if (drawing == null || !mounted) return;
    setState(
      () => _items
        ..add(_FixedItem(DrawingBlock(drawing)))
        ..add(_TextItem()),
    );
  }

  Future<void> _addImages({bool camera = false}) async {
    final paths = await ref
        .read(mediaStoreProvider)
        .pickImages(fromCamera: camera);
    if (paths.isEmpty || !mounted) return;
    setState(() {
      for (final path in paths) {
        _items.add(_FixedItem(ImageBlock(path: path)));
      }
      _items.add(_TextItem());
    });
  }

  Future<void> _toggleDictation() async {
    if (_dictating != null) {
      await _stopDictation();
      return;
    }
    final speech = ref.read(speechServiceProvider);
    final ok = await speech.init(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _dictating = null);
        }
      },
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition is not available on this device.'),
        ),
      );
      return;
    }
    final item = _TextItem(isTranscript: true);
    setState(() {
      _items.add(item);
      _dictating = item;
    });
    await speech.start(
      onWords: (words, _) {
        item.controller.text = words;
      },
    );
  }

  Future<void> _stopDictation() async {
    if (_dictating == null) return;
    await ref.read(speechServiceProvider).stop();
    if (mounted) setState(() => _dictating = null);
  }

  int get _wordCount =>
      _plainText().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _entryId == null ? 'New entry' : 'Edit entry',
              style: text.titleMedium,
            ),
            Text(
              DateFormat('EEE, d MMM · h:mm a').format(_createdAt),
              style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Read aloud',
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => ref.read(ttsServiceProvider).speak(_plainText()),
          ),
          const Gap(Space.xs),
          FilledButton.icon(
            key: const Key('save-entry'),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Save'),
          ),
          const Gap(Space.md),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.sm,
                Space.page,
                Space.xxxl,
              ),
              children: [
                if (widget.prompt != null) ...[
                  _PromptBanner(prompt: widget.prompt!),
                  const Gap(Space.md),
                ],
                _CheckInCard(
                  mood: _mood,
                  activities: _activities,
                  onMood: (m) => setState(() => _mood = m),
                  onActivities: (a) => setState(() => _activities = a),
                ),
                const Gap(Space.xl),
                TextField(
                  key: const Key('entry-title'),
                  controller: _title,
                  style: text.headlineSmall,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: null,
                  decoration: const InputDecoration(
                    hintText: 'Give today a title',
                    isCollapsed: true,
                  ),
                ),
                const Gap(Space.sm),
                for (final (index, item) in _items.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.xs),
                    child: switch (item) {
                      _TextItem(isTranscript: true) => _TranscriptField(
                        key: Key('entry-text-$index'),
                        controller: item.controller,
                        listening: identical(item, _dictating),
                      ),
                      _TextItem(:final controller) => TextField(
                        key: Key('entry-text-$index'),
                        controller: controller,
                        maxLines: null,
                        minLines: index == 0 ? 6 : 1,
                        style: text.entryBody,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: index == 0
                              ? 'How was today, in one line?'
                              : 'Keep writing…',
                        ),
                      ),
                      _FixedItem(:final block) => _FixedBlockView(
                        block: block,
                        onRemove: () => setState(() => _items.remove(item)),
                      ),
                    },
                  ),
                const Gap(Space.lg),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    for (final item in _items)
                      if (item is _TextItem) item.controller,
                  ]),
                  builder: (context, _) => _Footer(words: _wordCount),
                ),
              ],
            ),
      bottomNavigationBar: _EditorToolbar(
        dictating: _dictating != null,
        onText: () => setState(() => _items.add(_TextItem())),
        onDraw: _addDrawing,
        onPhotos: _addImages,
        onCamera: () => _addImages(camera: true),
        onDictate: _toggleDictation,
      ),
    );
  }
}

/// The prompt the entry started from.
class _PromptBanner extends StatelessWidget {
  const _PromptBanner({required this.prompt});

  final String prompt;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: Radii.tile,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.format_quote_rounded, color: scheme.primary),
          const Gap(Space.md),
          Expanded(
            child: Text(
              prompt,
              style: text.titleMedium?.copyWith(
                fontFamily: Fonts.display,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mood faces and activity chips, grouped in one card.
class _CheckInCard extends StatelessWidget {
  const _CheckInCard({
    required this.mood,
    required this.activities,
    required this.onMood,
    required this.onActivities,
  });

  final int? mood;
  final Set<String> activities;
  final ValueChanged<int?> onMood;
  final ValueChanged<Set<String>> onActivities;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.lg,
          Space.lg,
          Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How are you feeling?', style: text.titleMedium),
            const Gap(Space.md),
            MoodPicker(value: mood, onChanged: onMood),
            const Gap(Space.lg),
            Text(
              'What filled your day?',
              style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const Gap(Space.sm),
            ActivityChips(selected: activities, onChanged: onActivities),
          ],
        ),
      ),
    );
  }
}

/// A dictated passage: editable, marked with a mic, pulsing while listening.
class _TranscriptField extends StatelessWidget {
  const _TranscriptField({
    super.key,
    required this.controller,
    required this.listening,
  });

  final TextEditingController controller;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = listening ? scheme.error : scheme.tertiary;
    return AnimatedContainer(
      duration: Motion.medium,
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.md,
        Space.lg,
        Space.sm,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: Radii.tile,
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (listening)
                _PulsingDot(color: accent)
              else
                Icon(Icons.mic_rounded, size: 16, color: accent),
              const Gap(Space.sm),
              Text(
                listening ? 'Listening…' : 'Dictated',
                style: text.labelMedium?.copyWith(color: accent),
              ),
            ],
          ),
          TextField(
            controller: controller,
            maxLines: null,
            style: text.entryBody,
            decoration: const InputDecoration(
              hintText: 'Start speaking…',
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color});

  final Color color;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(_controller),
      child: Container(
        width: 10,
        height: 10,
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.words});

  final int words;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final style = text.labelMedium?.copyWith(color: scheme.onSurfaceVariant);
    return Row(
      children: [
        Icon(Icons.lock_outline_rounded, size: 14, color: style?.color),
        const Gap(Space.xs),
        Text('Encrypted on this phone', style: style),
        const Spacer(),
        Text('$words ${words == 1 ? 'word' : 'words'}', style: style),
      ],
    );
  }
}

/// Floating pill toolbar: add text, draw, photos, camera, and a mic button
/// that stretches into a red "Stop" while dictating.
class _EditorToolbar extends StatelessWidget {
  const _EditorToolbar({
    required this.dictating,
    required this.onText,
    required this.onDraw,
    required this.onPhotos,
    required this.onCamera,
    required this.onDictate,
  });

  final bool dictating;
  final VoidCallback onText;
  final VoidCallback onDraw;
  final VoidCallback onPhotos;
  final VoidCallback onCamera;
  final VoidCallback onDictate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Radii.xxl + 4),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.10),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Add text',
              icon: const Icon(Icons.notes_rounded),
              onPressed: onText,
            ),
            IconButton(
              tooltip: 'Draw',
              icon: const Icon(Icons.brush_outlined),
              onPressed: onDraw,
            ),
            IconButton(
              tooltip: 'Add photos',
              icon: const Icon(Icons.photo_library_outlined),
              onPressed: onPhotos,
            ),
            IconButton(
              tooltip: 'Take a photo',
              icon: const Icon(Icons.photo_camera_outlined),
              onPressed: onCamera,
            ),
            const Spacer(),
            Tooltip(
              message: dictating ? 'Stop' : 'Speak',
              child: Material(
                color: dictating ? scheme.error : scheme.primary,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onDictate,
                  child: AnimatedSize(
                    duration: Motion.medium,
                    curve: Motion.emphasized,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: dictating ? Space.lg : Space.md,
                        vertical: Space.md,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            dictating ? Icons.stop_rounded : Icons.mic_rounded,
                            color: dictating
                                ? scheme.onError
                                : scheme.onPrimary,
                          ),
                          if (dictating) ...[
                            const Gap(Space.sm),
                            Text(
                              'Stop',
                              style: text.labelLarge?.copyWith(
                                color: scheme.onError,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FixedBlockView extends StatelessWidget {
  const _FixedBlockView({required this.block, required this.onRemove});

  final EntryBlock block;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final child = switch (block) {
      DrawingBlock(:final drawing) => DrawingThumbnail(drawing, height: 240),
      ImageBlock(:final path) => MediaImage(path, height: 240),
      _ => const SizedBox.shrink(),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Stack(
        children: [
          child,
          Positioned(
            top: Space.sm,
            right: Space.sm,
            child: IconButton.filledTonal(
              tooltip: 'Remove',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
