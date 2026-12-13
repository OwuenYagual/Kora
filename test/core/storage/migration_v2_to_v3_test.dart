import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/core/storage/database_connection.dart';

void main() {
  late Directory directory;
  late File file;

  AppDatabase rawV2() =>
      AppDatabase(NativeDatabase(file, enableMigrations: false));

  DatabaseSession newSession() {
    final session = DatabaseSession(supportDirectory: () async => directory);
    addTearDown(session.close);
    return session;
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('kora_v2_migration_');
    addTearDown(() => directory.delete(recursive: true));
    file = File.fromUri(directory.uri.resolve('kora.sqlite'));
    final legacy = rawV2();
    try {
      await legacy.customStatement('PRAGMA journal_mode = DELETE');
      await legacy.customStatement(
        await File('test/core/storage/fixtures/schema_v2.sql').readAsString(),
      );
      await legacy.customStatement("""
        UPDATE storage_probe SET probe_bit = 1;
        INSERT INTO pets (id, name, species) VALUES
          (1, 'Luna', 'cat'), (8, 'Removida', 'dog');
        INSERT INTO pets (
          id, name, species, other_species, breed, sex, birth_date, photo_jpeg, thumbnail_jpeg
        ) VALUES
          (3, 'Luna', 'other', 'Conejo', 'Bélier', 'female', '2020-02-29', X'FFD800FF', X'FFD900FE'),
          (4, 'Sol', 'dog', NULL, NULL, NULL, '2023-02-30', NULL, NULL);
        DELETE FROM pets WHERE id = 8;
        """);
    } finally {
      await legacy.close();
    }
  });

  for (final mode in [null, 'dark', 'unknown']) {
    test('migrates and preserves v2 data with appearance $mode', () async {
      final legacy = rawV2();
      final Map<String, List<Map<String, Object?>>> originalData;
      try {
        if (mode != null) {
          await legacy.customStatement(
            'INSERT INTO appearance_preference VALUES (1, ?, ?)',
            [mode, 1735776000123],
          );
        }
        expect(await _version(legacy), 2);
        originalData = await _legacyData(legacy);
      } finally {
        await legacy.close();
      }
      final fresh = AppDatabase(NativeDatabase.memory());
      final freshSchema = await _schema(fresh);
      await fresh.close();

      final session = newSession();
      final migrated = await session.open();
      expect(await _version(migrated), 3);
      expect(await _schema(migrated), freshSchema);
      expect(await _legacyData(migrated), originalData);
      await session.close();

      final reopened = await newSession().open();
      expect(await _version(reopened), 3);
      expect(await _schema(reopened), freshSchema);
      expect(await _legacyData(reopened), originalData);
      expect(await _rows(reopened, 'SELECT * FROM vaccinations'), isEmpty);
      expect(
        await _rows(reopened, 'SELECT * FROM vaccination_completions'),
        isEmpty,
      );
      await reopened.customStatement(
        "INSERT INTO pets (name, species) VALUES ('Nora', 'dog')",
      );
      expect(await _rows(reopened, 'SELECT id FROM pets ORDER BY id'), [
        {'id': 1},
        {'id': 3},
        {'id': 4},
        {'id': 9},
      ]);
    });
  }

  test('a reader blocking commit leaves v2 intact and permits retry', () async {
    final reader = rawV2();
    final upgrader = AppDatabase(
      NativeDatabase(
        file,
        setup: (sqlite) => sqlite.execute('PRAGMA busy_timeout = 0'),
      ),
    );
    try {
      await reader.customStatement(
        "INSERT INTO appearance_preference VALUES (1, 'unknown', 123)",
      );
      final original = await file.readAsBytes();
      final originalSchema = await _schema(reader);
      final originalData = await _legacyData(reader);
      await reader.customStatement('BEGIN');
      await _rows(reader, 'SELECT * FROM pets');

      await expectLater(
        _version(upgrader),
        throwsA(
          isA<SqliteException>()
              .having((error) => error.resultCode, 'SQLITE_BUSY', 5)
              .having(
                (error) => error.causingStatement,
                'failed statement',
                startsWith('COMMIT'),
              ),
        ),
      );
      await upgrader.close();
      await reader.customStatement('ROLLBACK');
      expect(await file.readAsBytes(), original);
      expect(await _version(reader), 2);
      expect(await _schema(reader), originalSchema);
      expect(await _legacyData(reader), originalData);

      final migrated = await newSession().open();
      expect(await _version(migrated), 3);
      expect(await _legacyData(migrated), originalData);
    } finally {
      await upgrader.close();
      await reader.close();
    }
  });

  for (final (invalidSql, message) in [
    (
      'DROP TABLE pets; CREATE TABLE pets (id INTEGER PRIMARY KEY, name TEXT);',
      'Unrecognized v2 table structure: pets',
    ),
    ('DELETE FROM storage_probe', 'Invalid v2 storage probe'),
  ]) {
    test('preserves v2 when validation fails: $message', () async {
      final legacy = rawV2();
      try {
        await legacy.customStatement(invalidSql);
      } finally {
        await legacy.close();
      }
      final original = await file.readAsBytes();
      await expectLater(
        newSession().open(),
        throwsA(predicate((error) => error.toString().contains(message))),
      );
      expect(await file.readAsBytes(), original);
    });
  }
}

Future<int> _version(AppDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

Future<List<Map<String, Object?>>> _rows(AppDatabase db, String sql) async =>
    (await db.customSelect(sql).get()).map((row) => row.data).toList();

Future<List<Map<String, Object?>>> _schema(AppDatabase db) => _rows(db, """
  SELECT type, name, sql FROM sqlite_schema
  WHERE name NOT GLOB 'sqlite_*' ORDER BY name
  """);

Future<Map<String, List<Map<String, Object?>>>> _legacyData(
  AppDatabase db,
) async => {
  for (final table in ['storage_probe', 'appearance_preference', 'pets'])
    table: await _rows(db, 'SELECT * FROM $table ORDER BY id'),
  'sequence': await _rows(
    db,
    "SELECT * FROM sqlite_sequence WHERE name = 'pets'",
  ),
};
