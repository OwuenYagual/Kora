import 'dart:async';

import 'package:characters/characters.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_repository.dart';

void main() {
  late AppDatabase db;
  late VaccinationRepository repository;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repository = DriftVaccinationRepository(
      () async => db,
      countGraphemes: (text) => text.characters.length,
    );
    await db.customStatement("""
      INSERT INTO pets (id, name, species, birth_date)
      VALUES (1, 'Luna', 'cat', '2024-01-01'), (2, 'Sol', 'dog', NULL)
      """);
  });

  Iterable<int> ids(Iterable<Vaccination> entries) =>
      entries.map((entry) => entry.id);

  Future<List<Map<String, Object?>>> rows(String table) async =>
      (await db.customSelect('SELECT * FROM $table ORDER BY rowid').get())
          .map((row) => row.data)
          .toList();

  test(
    'distinguishes an empty history and reads only the requested pet',
    () async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
      VALUES
        (1, 1, 'Triple', '2023-12-01', '2024-01-01', NULL),
        (2, 1, 'triple', '2023-12-01', '2024-01-01', 'Dosis inicial'),
        (3, 1, 'Rabia', '2099-01-01', NULL, NULL)
      """);

      final history = await repository.watchHistory(1).first;
      expect(history.petId, 1);
      expect(ids(history.history), [3, 2, 1]);
      expect(ids(history.upcoming), [2, 1]);
      expect(history.ordinalById, {
        2: (position: 1, total: 2),
        1: (position: 2, total: 2),
      });
      expect(history.history[1].notes, 'Dosis inicial');
      expect(history.unreadableCount, 0);

      final empty = await repository.watchHistory(2).first;
      expect(empty.petId, 2);
      expect(empty.history, isEmpty);
      expect(empty.unreadableCount, 0);
    },
  );

  test(
    'isolates malformed dates and text without changing stored rows',
    () async {
      const tooLong = '👩🏽‍⚕️';
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
      VALUES
        (1, 1, 'Triple', '2024-02-29', '2024-03-01', NULL),
        (2, 1, 'Triple', '2024-02-30', '2024-03-01', NULL),
        (3, 1, 'Triple', '2024-01-30', '2024-02-30', NULL),
        (4, 1, '${tooLong * 81}', '2024-04-01', NULL, NULL),
        (5, 1, 'Triple', '2024-01-01', NULL, char(9)),
        (6, 2, 'Rabia', '2024-06-01', NULL, NULL)
      """);
      final original = await rows('vaccinations');

      final events = StreamIterator(repository.watchHistory(1));
      addTearDown(events.cancel);
      expect(await events.moveNext(), isTrue);
      final partial = events.current;
      expect(ids(partial.history), [1]);
      expect(ids(partial.upcoming), [1]);
      expect(partial.ordinalById, isEmpty);
      expect(partial.unreadableCount, 4);
      expect(await rows('vaccinations'), original);

      await db.customUpdate(
        'DELETE FROM vaccinations WHERE id = 1',
        updates: {db.vaccinations},
      );
      expect(await events.moveNext(), isTrue);
      final unreadable = events.current;
      expect(unreadable.history, isEmpty);
      expect(unreadable.upcoming, isEmpty);
      expect(unreadable.unreadableCount, 4);
      expect(await rows('vaccinations'), original.skip(1).toList());
      expect(ids((await repository.watchHistory(2).first).history), [6]);
    },
  );

  test(
    'isolates an incoherent chain and preserves a separate verified link',
    () async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES
        (1, 1, 'Triple', '2024-01-01', '2024-02-01'),
        (2, 1, 'triple', '2024-02-01', '2024-03-01'),
        (3, 1, 'Rabia', '2024-03-01', NULL),
        (4, 1, 'Moquillo', '2024-01-01', '2024-02-01'),
        (5, 1, 'moquillo', '2024-02-01', '2024-03-01');
      INSERT INTO vaccination_completions (pet_id, source_id, actual_id)
      VALUES (1, 1, 2), (1, 2, 3), (1, 4, 5);
      """);
      final originalDoses = await rows('vaccinations');
      final originalLinks = await rows('vaccination_completions');

      final history = await repository.watchHistory(1).first;
      expect(history.unreadableCount, 3);
      expect(ids(history.history), [5, 4]);
      expect(ids(history.upcoming), [5]);
      expect(
        history.completions.map(
          (link) => (link.petId, link.sourceId, link.actualId),
        ),
        [(1, 4, 5)],
      );
      expect(await rows('vaccinations'), originalDoses);
      expect(await rows('vaccination_completions'), originalLinks);
    },
  );

  test(
    'does not resolve a missing local endpoint against another pet',
    () async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES
        (1, 1, 'Triple', '2024-01-01', '2024-02-01'),
        (2, 2, 'Triple', '2024-02-01', NULL),
        (3, 1, 'Rabia', '2024-01-01', NULL);
      PRAGMA foreign_keys = OFF;
      INSERT INTO vaccination_completions (pet_id, source_id, actual_id)
      VALUES (1, 1, 2);
      PRAGMA foreign_keys = ON;
      """);
      final history = await repository.watchHistory(1).first;
      expect(history.unreadableCount, 1);
      expect(ids(history.history), [3]);
      expect(history.upcoming, isEmpty);
      expect(history.completions, isEmpty);
      expect(ids((await repository.watchHistory(2).first).history), [2]);
      expect(await rows('vaccination_completions'), [
        {'pet_id': 1, 'source_id': 1, 'actual_id': 2},
      ]);
    },
  );

  test('emits committed changes to both observed tables', () async {
    final events = StreamIterator(repository.watchHistory(1));
    addTearDown(events.cancel);
    expect(await events.moveNext(), isTrue);
    expect(events.current.history, isEmpty);

    await db.transaction(() async {
      await db.customInsert(
        """
        INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
        VALUES (1, 1, 'Triple', '2024-01-01', '2024-02-01'),
               (2, 1, 'Triple', '2024-02-01', NULL)
        """,
        updates: {db.vaccinations},
      );
    });
    expect(await events.moveNext(), isTrue);
    expect(ids(events.current.history), [2, 1]);
    expect(ids(events.current.upcoming), [1]);

    await db.customInsert(
      'INSERT INTO vaccination_completions (pet_id, source_id, actual_id) VALUES (1, 1, 2)',
      updates: {db.vaccinationCompletions},
    );
    expect(await events.moveNext(), isTrue);
    expect(ids(events.current.history), [2, 1]);
    expect(events.current.upcoming, isEmpty);
    expect(events.current.completions.single.actualId, 2);

    await db.customUpdate(
      'DELETE FROM vaccination_completions WHERE pet_id = 1 AND source_id = 1',
      updates: {db.vaccinationCompletions},
    );
    expect(await events.moveNext(), isTrue);
    expect(ids(events.current.upcoming), [1]);
  });

  test('delivers a real query failure as a stream error', () async {
    await db.customStatement('DROP TABLE vaccination_completions');
    await expectLater(
      repository.watchHistory(1).first,
      throwsA(
        isA<SqliteException>().having(
          (error) => error.message,
          'message',
          contains('no such table'),
        ),
      ),
    );
  });
}
