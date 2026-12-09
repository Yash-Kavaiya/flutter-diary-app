import 'package:diary_app/core/database/app_database.dart';
import 'package:diary_app/features/entries/data/entries_repository.dart';
import 'package:diary_app/features/entries/domain/entry_block.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late EntriesRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = EntriesRepository(db, clock: () => DateTime(2026, 12, 9, 21));
  });
  tearDown(() => db.close());

  test('saves an entry with mixed blocks and reads it back in order', () async {
    final id = await repo.saveEntry(
      title: 'Monday',
      mood: 4,
      activities: ['work'],
      blocks: const [
        TextBlock('Long day at work'),
        ImageBlock(path: 'p.jpg'),
        TranscriptBlock(text: 'spoke on the commute'),
      ],
    );

    final entry = await repo.getEntry(id);
    expect(entry!.title, 'Monday');
    expect(entry.mood, 4);
    expect(entry.blocks.map((b) => b.type), [
      BlockType.text,
      BlockType.image,
      BlockType.transcript,
    ]);
    expect(entry.modesUsed, {'text', 'image', 'voice'});
    expect(entry.wordCount, 8);
    expect(await repo.pendingOutboxCount(), 1);
  });

  test('editing replaces blocks and queues an update', () async {
    final id = await repo.saveEntry(
      title: 'a',
      blocks: const [TextBlock('one')],
    );
    await repo.saveEntry(id: id, title: 'b', blocks: const [TextBlock('two')]);

    final entry = await repo.getEntry(id);
    expect(entry!.title, 'b');
    expect(entry.blocks.single, isA<TextBlock>());
    expect((entry.blocks.single as TextBlock).text, 'two');
    expect(await repo.pendingOutboxCount(), 2);
  });

  test('trash hides the entry from the timeline', () async {
    final id = await repo.saveEntry(
      title: 'gone',
      blocks: const [TextBlock('x')],
    );
    expect(await repo.allEntries(), hasLength(1));
    await repo.moveToTrash(id);
    expect(await repo.allEntries(), isEmpty);
  });
}
