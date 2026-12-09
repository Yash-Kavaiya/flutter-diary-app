import 'package:drift/drift.dart';

/// Local tables. The phone's encrypted database is the source of truth;
/// the cloud (later) only keeps encrypted copies. See the plan's data model.

class Journals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get color => integer().withDefault(const Constant(0xFF5B6CFF))();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Entries extends Table {
  TextColumn get id => text()();
  TextColumn get journalId => text().references(Journals, #id)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// Calendar day in the user's local time, `yyyy-MM-dd`.
  TextColumn get localDate => text()();
  TextColumn get title => text().withDefault(const Constant(''))();

  /// 1 (awful) to 5 (great). Null when the user skipped the check-in.
  IntColumn get mood => integer().nullable()();

  /// Comma-separated activity chips, e.g. `work,exercise`.
  TextColumn get activities => text().withDefault(const Constant(''))();

  /// Comma-separated tags.
  TextColumn get tags => text().withDefault(const Constant(''))();
  IntColumn get wordCount => integer().withDefault(const Constant(0))();

  /// Comma-separated entry modes used: text, drawing, image, voice.
  TextColumn get modesUsed => text().withDefault(const Constant(''))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  /// `pending` until the sync engine (later phase) uploads it.
  TextColumn get syncState => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One entry is a container of ordered blocks: text, drawing, image,
/// transcript. `payload` is JSON whose shape depends on [type].
class Blocks extends Table {
  TextColumn get id => text()();
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortOrder => integer()();
  TextColumn get type => text()();
  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Every local write adds a row here; the sync worker drains it later.
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}
