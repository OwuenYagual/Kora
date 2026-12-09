import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';

void main() {
  test('a new v1 database contains only the two initial rows', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 1);
    final tables = await db.customSelect("""
      SELECT name FROM sqlite_schema
      WHERE type = 'table' AND name NOT GLOB 'sqlite_*'
      ORDER BY name
    """).get();
    expect(tables.map((row) => row.read<String>('name')), [
      'appearance_preference',
      'initial_registry_state',
      'storage_probe',
    ]);

    final probe = await db
        .customSelect('SELECT * FROM storage_probe')
        .getSingle();
    expect(probe.data, {'id': 1, 'probe_bit': 0});
    final registry = await db
        .customSelect('SELECT * FROM initial_registry_state')
        .getSingle();
    expect(registry.data, {'id': 1, 'state': 'empty'});
    expect(
      await db.customSelect('SELECT * FROM appearance_preference').get(),
      isEmpty,
    );
  });

  test(
    'SQLite enforces singleton rows and valid probe and registry values',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      for (final statement in [
        'UPDATE storage_probe SET id = 2',
        'UPDATE storage_probe SET probe_bit = 2',
        'UPDATE storage_probe SET probe_bit = NULL',
        'UPDATE initial_registry_state SET id = 2',
        "UPDATE initial_registry_state SET state = 'unknown'",
        'UPDATE initial_registry_state SET state = NULL',
        "INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (2, 'light', 0)",
        'INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (1, NULL, 0)',
        "INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (1, 'dark', NULL)",
      ]) {
        await expectLater(
          db.customStatement(statement),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.resultCode,
              'constraint violation',
              19,
            ),
          ),
          reason: statement,
        );
      }
      await db.customStatement('UPDATE storage_probe SET probe_bit = 1');
      await db.customStatement(
        "INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (1, 'unrecognized', 123)",
      );
      final preference = await db
          .customSelect('SELECT * FROM appearance_preference')
          .getSingle();
      expect(preference.data, {
        'id': 1,
        'mode': 'unrecognized',
        'updated_at_utc_ms': 123,
      });
    },
  );

  test('a rejected seed rolls back the entire new schema', () async {
    late List<String> Function() persistedTables;
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (sqlite) {
          // SQLite resolves the seed insert against this temporary table first.
          sqlite.execute(
            'CREATE TEMP TABLE initial_registry_state (id INTEGER, state TEXT)',
          );
          sqlite.execute("""
        CREATE TEMP TRIGGER reject_seed BEFORE INSERT ON initial_registry_state
        BEGIN SELECT RAISE(ABORT, 'rejected registry seed'); END
      """);
          persistedTables = () => sqlite
              .select(
                "SELECT name FROM main.sqlite_schema WHERE type = 'table'",
              )
              .map((row) => row['name'] as String)
              .toList();
        },
      ),
    );
    addTearDown(db.close);

    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(
        isA<SqliteException>().having(
          (e) => e.message,
          'message',
          contains('rejected registry seed'),
        ),
      ),
    );
    expect(persistedTables(), isEmpty);
  });
}
