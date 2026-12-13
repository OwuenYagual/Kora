import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';

void main() {
  test('a new v3 database contains only the initial probe row', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
    final tables = await db.customSelect("""
      SELECT name FROM sqlite_schema
      WHERE type = 'table' AND name NOT GLOB 'sqlite_*'
      ORDER BY name
    """).get();
    expect(tables.map((row) => row.read<String>('name')), [
      'appearance_preference',
      'pets',
      'storage_probe',
      'vaccination_completions',
      'vaccinations',
    ]);

    final probe = await db
        .customSelect('SELECT * FROM storage_probe')
        .getSingle();
    expect(probe.data, {'id': 1, 'probe_bit': 0});
    expect(await db.customSelect('SELECT * FROM pets').get(), isEmpty);
    expect(await db.customSelect('SELECT * FROM vaccinations').get(), isEmpty);
    expect(
      await db.customSelect('SELECT * FROM vaccination_completions').get(),
      isEmpty,
    );
    expect(
      await db.customSelect('SELECT * FROM appearance_preference').get(),
      isEmpty,
    );
  });

  test(
    'the history index orders dates and IDs descending within a pet',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final index = await db
          .customSelect("PRAGMA index_xinfo('idx_vaccinations_pet_history')")
          .get();
      expect(
        index
            .where((row) => row.read<int>('key') == 1)
            .map((row) => (row.read<String>('name'), row.read<int>('desc'))),
        [('pet_id', 0), ('applied_on', 1), ('id', 1)],
      );
    },
  );

  test('SQLite protects vaccinations and both ends of a completion', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final foreignKeys = await db
        .customSelect('PRAGMA foreign_keys')
        .getSingle();
    expect(foreignKeys.read<int>('foreign_keys'), 1);
    await db.customStatement("""
      INSERT INTO pets (id, name, species)
      VALUES (1, 'Luna', 'cat'), (2, 'Luna', 'cat');
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES
        (1, 1, 'Triple', '2024-01-01', '2024-02-01'),
        (2, 1, 'Triple', '2024-02-01', '2024-03-01'),
        (3, 1, 'Triple', '2024-02-01', NULL),
        (4, 2, 'Triple', '2024-02-01', NULL);
      """);

    const completion = 'INSERT INTO vaccination_completions VALUES';
    await db.customStatement('$completion (1, 1, 2)');
    for (final statement in [
      "INSERT INTO vaccinations (pet_id, name, applied_on) VALUES (99, 'Triple', '2024-02-01')",
      "UPDATE vaccinations SET name = X'FF' WHERE id = 3",
      "UPDATE vaccinations SET name = ' ' WHERE id = 3",
      "UPDATE vaccinations SET applied_on = '2024-2-01' WHERE id = 3",
      "UPDATE vaccinations SET applied_on = X'323032342D30322D3031' WHERE id = 3",
      "UPDATE vaccinations SET next_due_on = '2024-02-01' WHERE id = 3",
      "UPDATE vaccinations SET next_due_on = '2024-03-1' WHERE id = 3",
      "UPDATE vaccinations SET notes = X'FF' WHERE id = 3",
      "UPDATE vaccinations SET notes = ' ' WHERE id = 3",
      '$completion (1, 3, 3)',
      '$completion (1, 1, 3)',
      '$completion (1, 3, 2)',
      '$completion (1, 3, 4)',
      '$completion (2, 3, 4)',
      'DELETE FROM vaccinations WHERE id = 1',
      'DELETE FROM vaccinations WHERE id = 2',
      'UPDATE vaccinations SET id = 9 WHERE id = 1',
      'UPDATE vaccinations SET id = 9 WHERE id = 2',
      'DELETE FROM pets WHERE id = 1',
      'UPDATE pets SET id = 9 WHERE id = 1',
    ]) {
      await expectLater(
        db.customStatement(statement),
        throwsA(
          isA<SqliteException>().having((e) => e.resultCode, 'constraint', 19),
        ),
        reason: statement,
      );
    }

    await db.customStatement('$completion (1, 2, 3)');
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('SQLite enforces singleton rows and valid probe and pet values', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    for (final statement in [
      'UPDATE storage_probe SET id = 2',
      'UPDATE storage_probe SET probe_bit = 2',
      'UPDATE storage_probe SET probe_bit = NULL',
      "INSERT INTO pets (species) VALUES ('dog')",
      "INSERT INTO pets (name) VALUES ('Luna')",
      "INSERT INTO pets (name, species) VALUES ('  ', 'dog')",
      "INSERT INTO pets (name, species) VALUES ('Luna', 'unknown')",
      "INSERT INTO pets (name, species) VALUES ('Luna', 'other')",
      "INSERT INTO pets (name, species, other_species) VALUES ('Luna', 'other', ' ')",
      "INSERT INTO pets (name, species, other_species) VALUES ('Luna', 'dog', 'Cat')",
      "INSERT INTO pets (name, species, sex) VALUES ('Luna', 'cat', 'unknown')",
      "INSERT INTO pets (name, species, birth_date) VALUES ('Luna', 'cat', '2020-1-1')",
      "INSERT INTO pets (name, species, photo_jpeg) VALUES ('Luna', 'cat', X'FF')",
      "INSERT INTO pets (name, species, thumbnail_jpeg) VALUES ('Luna', 'cat', X'FF')",
      "INSERT INTO pets (name, species, photo_jpeg, thumbnail_jpeg) VALUES ('Luna', 'cat', X'', X'FF')",
      "INSERT INTO pets (name, species, photo_jpeg, thumbnail_jpeg) VALUES ('Luna', 'cat', 'text', X'FF')",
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
    for (var index = 0; index < 2; index++) {
      await db.customStatement(
        "INSERT INTO pets (name, species) VALUES ('Luna', 'cat')",
      );
    }
    final pets = await db.customSelect('SELECT * FROM pets ORDER BY id').get();
    expect(pets.map((pet) => pet.read<int>('id')), [1, 2]);
    expect(pets.first.data, {
      'id': 1,
      'name': 'Luna',
      'species': 'cat',
      'other_species': null,
      'breed': null,
      'sex': null,
      'birth_date': null,
      'photo_jpeg': null,
      'thumbnail_jpeg': null,
    });
    await db.customStatement("""
      INSERT INTO pets (
        name, species, other_species, breed, sex, birth_date, photo_jpeg, thumbnail_jpeg
      ) VALUES ('Nora', 'other', 'Rabbit', 'Lionhead', 'female', '2020-02-29', X'FFD8', X'FFD9')
    """);
    final other = await db
        .customSelect("SELECT * FROM pets WHERE species = 'other'")
        .getSingle();
    expect(other.data, {
      'id': 3,
      'name': 'Nora',
      'species': 'other',
      'other_species': 'Rabbit',
      'breed': 'Lionhead',
      'sex': 'female',
      'birth_date': '2020-02-29',
      'photo_jpeg': [255, 216],
      'thumbnail_jpeg': [255, 217],
    });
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
  });

  test('a rejected seed rolls back the entire new schema', () async {
    late List<String> Function() persistedTables;
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (sqlite) {
          // SQLite resolves the seed insert against this temporary table first.
          sqlite.execute(
            'CREATE TEMP TABLE storage_probe (id INTEGER, probe_bit INTEGER)',
          );
          sqlite.execute("""
        CREATE TEMP TRIGGER reject_seed BEFORE INSERT ON storage_probe
        BEGIN SELECT RAISE(ABORT, 'rejected probe seed'); END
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
          contains('rejected probe seed'),
        ),
      ),
    );
    expect(persistedTables(), isEmpty);
  });
}
