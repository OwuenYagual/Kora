import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/core/storage/database_connection.dart';

void main() {
  late Directory directory;
  late File file;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('kora_migration_');
    file = File.fromUri(directory.uri.resolve('kora.sqlite'));
    addTearDown(() => directory.delete(recursive: true));
    final schema = await File('test/core/storage/fixtures/schema_v1.sql')
        .readAsString();
    final database = AppDatabase(NativeDatabase(file, enableMigrations: false));
    try {
      await database.customStatement('PRAGMA journal_mode = DELETE');
      await database.customStatement(schema);
      await database.customStatement('UPDATE storage_probe SET probe_bit = 1');
    } finally {
      await database.close();
    }
  });

  DatabaseSession newSession() {
    final session = DatabaseSession(supportDirectory: () async => directory);
    addTearDown(session.close);
    return session;
  }

  Future<int> version(AppDatabase database) async =>
      (await database.customSelect('PRAGMA user_version').getSingle())
          .read<int>('user_version');

  Future<List<Map<String, Object?>>> schema(AppDatabase database) async =>
      (await database
              .customSelect(
                "SELECT type, name, sql FROM sqlite_schema "
                "WHERE name NOT GLOB 'sqlite_*' ORDER BY name",
              )
              .get())
          .map((row) => row.data)
          .toList();

  for (final mode in [null, 'dark', 'unknown']) {
    test('migrates and preserves appearance $mode across reopen', () async {
      if (mode != null) {
        final original = AppDatabase(
          NativeDatabase(file, enableMigrations: false),
        );
        try {
          await original.customStatement(
            'INSERT INTO appearance_preference VALUES (1, ?, 123)',
            [mode],
          );
        } finally {
          await original.close();
        }
      }
      final installed = AppDatabase(NativeDatabase.memory());
      final installedSchema = await schema(installed);
      await installed.close();

      final first = newSession();
      expect(await version(await first.open()), 3);
      await first.close();
      final reopened = await newSession().open();
      expect(await version(reopened), 3);
      expect(await reopened.customSelect('SELECT * FROM pets').get(), isEmpty);
      expect(
        await reopened.customSelect('SELECT * FROM vaccinations').get(),
        isEmpty,
      );
      expect(
        await reopened
            .customSelect('SELECT * FROM vaccination_completions')
            .get(),
        isEmpty,
      );
      expect(await schema(reopened), installedSchema);
      expect(
        (await reopened.select(reopened.storageProbe).getSingle()).probeBit,
        1,
      );
      final preference = await reopened
          .customSelect('SELECT * FROM appearance_preference')
          .getSingleOrNull();
      expect(
        preference?.data,
        mode == null ? null : {'id': 1, 'mode': mode, 'updated_at_utc_ms': 123},
      );
    });
  }

  test('a reader blocking commit leaves v1 intact and permits retry', () async {
    final reader = AppDatabase(NativeDatabase(file, enableMigrations: false));
    final originalSchema = await schema(reader);
    final upgrader = AppDatabase(
      NativeDatabase(
        file,
        setup: (sqlite) => sqlite.execute('PRAGMA busy_timeout = 0'),
      ),
    );
    try {
      await reader.customStatement(
        'INSERT INTO appearance_preference VALUES (1, ?, 123)',
        ['dark'],
      );
      await reader.customStatement('BEGIN');
      await reader.customSelect('SELECT * FROM initial_registry_state').get();
      await expectLater(
        version(upgrader),
        throwsA(
          isA<SqliteException>()
              .having((error) => error.resultCode, 'SQLITE_BUSY', 5)
              .having(
                (error) => error.causingStatement,
                'statement that failed',
                startsWith('COMMIT'),
              ),
        ),
      );
    } finally {
      await reader.close();
      await upgrader.close();
    }
    final preserved = AppDatabase(
      NativeDatabase(file, enableMigrations: false),
    );
    try {
      expect(await version(preserved), 1);
      expect(
        (await preserved
                .customSelect('SELECT * FROM initial_registry_state')
                .getSingle())
            .data,
        {'id': 1, 'state': 'empty'},
      );
      expect(
        (await preserved
                .customSelect('SELECT * FROM storage_probe')
                .getSingle())
            .data,
        {'id': 1, 'probe_bit': 1},
      );
      expect(
        (await preserved
                .customSelect('SELECT * FROM appearance_preference')
                .getSingle())
            .data,
        {'id': 1, 'mode': 'dark', 'updated_at_utc_ms': 123},
      );
      expect(await schema(preserved), originalSchema);
    } finally {
      await preserved.close();
    }
    expect(await version(await newSession().open()), 3);
  });

  for (final invalidMarker in [
    'DELETE FROM initial_registry_state',
    "UPDATE initial_registry_state SET state = 'invalid'",
    "UPDATE initial_registry_state SET state = X'FF'",
    'UPDATE initial_registry_state SET id = 2',
  ]) {
    test('rejects an invalid v1 marker: $invalidMarker', () async {
      final legacy = AppDatabase(NativeDatabase(file, enableMigrations: false));
      try {
        await legacy.customStatement('PRAGMA ignore_check_constraints = ON');
        await legacy.customStatement(invalidMarker);
      } finally {
        await legacy.close();
      }
      final original = await file.readAsBytes();
      await expectLater(
        newSession().open(),
        throwsA(
          isA<Object>().having(
            (error) => error.toString(),
            'message',
            contains('Invalid v1 registry marker'),
          ),
        ),
      );
      expect(await file.readAsBytes(), original);
    });
  }

  test(
    'rejects a v1 schema with the expected columns but missing constraints',
    () async {
      final legacy = AppDatabase(NativeDatabase(file, enableMigrations: false));
      try {
        await legacy.customStatement("""
          DROP TABLE storage_probe;
          CREATE TABLE storage_probe (id INTEGER PRIMARY KEY, probe_bit INTEGER NOT NULL);
          INSERT INTO storage_probe VALUES (1, 1);
        """);
      } finally {
        await legacy.close();
      }
      final original = await file.readAsBytes();
      await expectLater(
        newSession().open(),
        throwsA(
          isA<Object>().having(
            (error) => error.toString(),
            'message',
            contains('Unrecognized v1 table structure: storage_probe'),
          ),
        ),
      );
      expect(await file.readAsBytes(), original);
    },
  );
}
