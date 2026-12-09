import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../app/app_config.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/diary_entry.dart';
import '../domain/entry_block.dart';

part 'entries_repository.g.dart';

/// Reads and writes entries in the local database. Every write happens in one
/// transaction and adds an outbox row for the future sync engine.
class EntriesRepository {
  EntriesRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  Future<String> ensureDefaultJournal() async {
    final existing =
        await (_db.select(_db.journals)
              ..where((j) => j.archived.equals(false))
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    final id = _uuid.v7();
    await _db
        .into(_db.journals)
        .insert(
          JournalsCompanion.insert(
            id: id,
            name: AppConfig.defaultJournalName,
            createdAt: _clock(),
          ),
        );
    return id;
  }

  /// All entries that are not in the trash, newest first.
  Stream<List<DiaryEntry>> watchEntries() {
    final query = _db.select(_db.entries)
      ..where((e) => e.deletedAt.isNull())
      ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]);
    return query.watch().asyncMap(_withBlocks);
  }

  Future<List<DiaryEntry>> allEntries() {
    final query = _db.select(_db.entries)
      ..where((e) => e.deletedAt.isNull())
      ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]);
    return query.get().then(_withBlocks);
  }

  Future<DiaryEntry?> getEntry(String id) async {
    final row = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return (await _withBlocks([row])).single;
  }

  /// Creates a new entry when [id] is null, otherwise replaces its content.
  Future<String> saveEntry({
    String? id,
    required String title,
    required List<EntryBlock> blocks,
    int? mood,
    List<String> activities = const [],
  }) {
    assert(mood == null || (mood >= 1 && mood <= 5));
    return _db.transaction(() async {
      final now = _clock();
      final journalId = await ensureDefaultJournal();
      final entryId = id ?? _uuid.v7();
      final draft = DiaryEntry(
        id: entryId,
        journalId: journalId,
        createdAt: now,
        updatedAt: now,
        title: title,
        mood: mood,
        activities: activities,
        blocks: blocks,
      );

      final existing = id == null
          ? null
          : await (_db.select(
              _db.entries,
            )..where((e) => e.id.equals(id))).getSingleOrNull();

      if (existing == null) {
        await _db
            .into(_db.entries)
            .insert(
              EntriesCompanion.insert(
                id: entryId,
                journalId: journalId,
                createdAt: now,
                updatedAt: now,
                localDate: DateFormat('yyyy-MM-dd').format(now),
                title: Value(title),
                mood: Value(mood),
                activities: Value(activities.join(',')),
                wordCount: Value(draft.wordCount),
                modesUsed: Value(draft.modesUsed.join(',')),
              ),
            );
      } else {
        await (_db.update(
          _db.entries,
        )..where((e) => e.id.equals(entryId))).write(
          EntriesCompanion(
            updatedAt: Value(now),
            title: Value(title),
            mood: Value(mood),
            activities: Value(activities.join(',')),
            wordCount: Value(draft.wordCount),
            modesUsed: Value(draft.modesUsed.join(',')),
            version: Value(existing.version + 1),
            syncState: const Value('pending'),
          ),
        );
        await (_db.delete(
          _db.blocks,
        )..where((b) => b.entryId.equals(entryId))).go();
      }

      for (final (index, block) in blocks.indexed) {
        await _db
            .into(_db.blocks)
            .insert(
              BlocksCompanion.insert(
                id: _uuid.v7(),
                entryId: entryId,
                sortOrder: index,
                type: block.type.name,
                payload: block.encodePayload(),
              ),
            );
      }
      await _enqueue(entryId, existing == null ? 'create' : 'update', now);
      return entryId;
    });
  }

  /// Moves an entry to the trash. Purging after 30 days comes later.
  Future<void> moveToTrash(String id) {
    return _db.transaction(() async {
      final now = _clock();
      await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await _enqueue(id, 'delete', now);
    });
  }

  Future<int> pendingOutboxCount() async {
    final count = _db.outbox.id.count();
    final row = await (_db.selectOnly(
      _db.outbox,
    )..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> _enqueue(String entryId, String operation, DateTime now) => _db
      .into(_db.outbox)
      .insert(
        OutboxCompanion.insert(
          entity: 'entry',
          entityId: entryId,
          operation: operation,
          createdAt: now,
        ),
      );

  Future<List<DiaryEntry>> _withBlocks(List<Entry> rows) async {
    if (rows.isEmpty) return const [];
    final blockRows =
        await (_db.select(_db.blocks)
              ..where((b) => b.entryId.isIn(rows.map((r) => r.id)))
              ..orderBy([(b) => OrderingTerm.asc(b.sortOrder)]))
            .get();
    final byEntry = <String, List<EntryBlock>>{};
    for (final b in blockRows) {
      byEntry
          .putIfAbsent(b.entryId, () => [])
          .add(EntryBlock.decode(b.type, b.payload));
    }
    return [
      for (final r in rows)
        DiaryEntry(
          id: r.id,
          journalId: r.journalId,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
          title: r.title,
          mood: r.mood,
          activities: r.activities.isEmpty ? const [] : r.activities.split(','),
          isFavorite: r.isFavorite,
          blocks: byEntry[r.id] ?? const [],
        ),
    ];
  }
}

@Riverpod(keepAlive: true)
EntriesRepository entriesRepository(Ref ref) =>
    EntriesRepository(ref.watch(appDatabaseProvider));

@riverpod
Stream<List<DiaryEntry>> timeline(Ref ref) =>
    ref.watch(entriesRepositoryProvider).watchEntries();

@riverpod
Future<DiaryEntry?> entry(Ref ref, String id) =>
    ref.watch(entriesRepositoryProvider).getEntry(id);
