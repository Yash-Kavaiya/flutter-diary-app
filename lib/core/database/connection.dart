import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../security/database_key_store.dart';

/// Opens the on-device database, encrypted with SQLite3MultipleCiphers.
///
/// Encryption is enabled by the `hooks: user_defines: sqlite3: source: sqlite3mc`
/// block in pubspec.yaml (drift 2.32+). The key comes from the platform
/// keystore through [DatabaseKeyStore].
QueryExecutor openEncryptedConnection({DatabaseKeyStore? keyStore}) {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'diary.sqlite'));
    final key = await (keyStore ?? DatabaseKeyStore()).readOrCreateKey();
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        assert(
          _hasCipher(rawDb),
          'sqlite3mc is not bundled; check pubspec hooks',
        );
        // The key is base64url, so it never contains a single quote.
        rawDb.execute("PRAGMA key = '$key';");
      },
    );
  });
}

bool _hasCipher(Database db) => db.select('PRAGMA cipher;').isNotEmpty;
