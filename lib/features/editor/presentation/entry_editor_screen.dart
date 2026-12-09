import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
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
  const EntryEditorScreen({super.key, this.entryId});

  final String? entryId;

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

  @override
  void initState() {
    super.initState();
    _entryId = widget.entryId;
    if (_entryId != null) _load(_entryId!);
  }

  Future<void> _load(String id) async {
    setState(() => _loading = true);
    final entry = await ref.read(entriesRepositoryProvider).getEntry(id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (entry == null) return;
      _title.text = entry.title;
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_entryId == null ? 'New entry' : 'Edit entry'),
        actions: [
          IconButton(
            tooltip: 'Read aloud',
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => ref.read(ttsServiceProvider).speak(_plainText()),
          ),
          FilledButton(
            key: const Key('save-entry'),
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Text(
                  'How are you feeling?',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                MoodPicker(
                  value: _mood,
                  onChanged: (m) => setState(() => _mood = m),
                ),
                const SizedBox(height: 8),
                ActivityChips(
                  selected: _activities,
                  onChanged: (a) => setState(() => _activities = a),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('entry-title'),
                  controller: _title,
                  style: Theme.of(context).textTheme.titleLarge,
                  decoration: const InputDecoration(
                    hintText: 'Title (optional)',
                    border: InputBorder.none,
                  ),
                ),
                for (final (index, item) in _items.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: switch (item) {
                      _TextItem(:final controller, :final isTranscript) =>
                        TextField(
                          key: Key('entry-text-$index'),
                          controller: controller,
                          maxLines: null,
                          decoration: InputDecoration(
                            hintText: isTranscript
                                ? 'Listening…'
                                : (index == 0
                                      ? 'How was today, in one line?'
                                      : 'Keep writing…'),
                            border: InputBorder.none,
                            prefixIcon: isTranscript
                                ? Icon(
                                    Icons.mic,
                                    color: identical(item, _dictating)
                                        ? scheme.error
                                        : scheme.outline,
                                  )
                                : null,
                          ),
                        ),
                      _FixedItem(:final block) => _FixedBlockView(
                        block: block,
                        onRemove: () => setState(() => _items.remove(item)),
                      ),
                    },
                  ),
              ],
            ),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              tooltip: 'Add text',
              icon: const Icon(Icons.notes),
              onPressed: () => setState(() => _items.add(_TextItem())),
            ),
            IconButton(
              tooltip: 'Draw',
              icon: const Icon(Icons.brush_outlined),
              onPressed: _addDrawing,
            ),
            IconButton(
              tooltip: 'Add photos',
              icon: const Icon(Icons.photo_library_outlined),
              onPressed: _addImages,
            ),
            IconButton(
              tooltip: 'Take a photo',
              icon: const Icon(Icons.photo_camera_outlined),
              onPressed: () => _addImages(camera: true),
            ),
            IconButton.filled(
              tooltip: _dictating == null ? 'Speak' : 'Stop',
              isSelected: _dictating != null,
              icon: Icon(_dictating == null ? Icons.mic_none : Icons.stop),
              onPressed: _toggleDictation,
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
      DrawingBlock(:final drawing) => DrawingThumbnail(drawing, height: 220),
      ImageBlock(:final path) => MediaImage(path, height: 220),
      _ => const SizedBox.shrink(),
    };
    return Stack(
      children: [
        child,
        Positioned(
          top: 4,
          right: 4,
          child: IconButton.filledTonal(
            tooltip: 'Remove',
            icon: const Icon(Icons.close, size: 18),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
