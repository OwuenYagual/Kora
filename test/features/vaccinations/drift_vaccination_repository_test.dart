import 'dart:async';

import 'package:characters/characters.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_draft.dart';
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
      localToday: () => DateTime(2024, 10, 1),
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

  const draft = VaccinationDraft(name: ' Triple ', appliedOn: '2024-05-01');

  Future<void> seedCreateChoices() => db.customStatement("""
    INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on) VALUES
      (1, 1, 'Triple', '2024-02-01', '2024-06-01'),
      (2, 1, 'Triple', '2024-03-01', '2024-04-01'),
      (3, 1, 'TRIPLE', '2024-05-01', NULL),
      (4, 2, 'Triple', '2024-03-01', '2024-04-01')
    """);

  test(
    'uses the current birth date and blocks missing or unreadable histories',
    () async {
      await db.customStatement(
        "UPDATE pets SET birth_date = '2024-05-02' WHERE id = 1",
      );
      final result = await repository.create(1, draft);
      expect(
        (result as VaccinationInvalid).errors.appliedOn,
        VaccinationFieldError.beforeBirth,
      );
      expect(await repository.create(99, draft), isA<VaccinationMissing>());
      expect(await rows('vaccinations'), isEmpty);

      await db.customStatement("""
      UPDATE pets SET birth_date = NULL WHERE id = 1;
      INSERT INTO vaccinations (pet_id, name, applied_on)
      VALUES (1, 'Triple', '2024-02-30')
      """);
      expect(await repository.create(1, draft), isA<VaccinationReadBlocked>());
      await db.customStatement('DROP TABLE vaccination_completions');
      expect(await repository.create(2, draft), isA<VaccinationReadBlocked>());
      expect((await rows('vaccinations')).length, 1);
    },
  );

  test(
    'asks about duplicates first and explicitly supports skipping a forecast',
    () async {
      await seedCreateChoices();
      final duplicate =
          await repository.create(1, draft) as VaccinationDuplicateQuestion;
      expect(ids(duplicate.entries), [3]);
      final forecast = await repository.create(
        1,
        draft,
        duplicate.approve(),
      ) as VaccinationForecastQuestion;
      expect(ids(forecast.entries), [2, 1]);
      expect((await rows('vaccinations')).length, 4);
      expect(await rows('vaccination_completions'), isEmpty);
      final saved = await repository.create(
        1,
        draft,
        forecast.skip(),
      ) as VaccinationSaved;
      expect(saved.id, 5);
      expect(await rows('vaccination_completions'), isEmpty);
    },
  );

  test(
    'revalidates duplicate and forecast contents before applying decisions',
    () async {
      await seedCreateChoices();
      final duplicate =
          await repository.create(1, draft) as VaccinationDuplicateQuestion;
      final original = await repository.create(
        1,
        draft,
        duplicate.approve(),
      ) as VaccinationForecastQuestion;
      await db.customStatement(
        "UPDATE vaccinations SET next_due_on = '2024-06-02' WHERE id = 1",
      );
      final refreshed = await repository.create(
        1,
        draft,
        original.choose(1),
      ) as VaccinationForecastQuestion;
      expect(refreshed.entries.last.nextDueOn, '2024-06-02');
      await db.customStatement(
        "UPDATE vaccinations SET notes = 'revised' WHERE id = 3",
      );
      final reconfirm = await repository.create(
        1,
        draft,
        refreshed.choose(2),
      ) as VaccinationDuplicateQuestion;
      expect(reconfirm.entries.single.notes, 'revised');
      final finalQuestion = await repository.create(
        1,
        draft,
        reconfirm.approve(),
      ) as VaccinationForecastQuestion;
      final saved = await repository.create(
        1,
        draft,
        finalQuestion.choose(2),
      ) as VaccinationSaved;
      expect(await rows('vaccination_completions'), [
        {'pet_id': 1, 'source_id': 2, 'actual_id': saved.id},
      ]);
    },
  );

  test(
    'allows partial histories and limits both questions to readable entries',
    () async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on) VALUES
        (1, 1, 'Triple', '2024-02-29', '2024-03-01'),
        (2, 1, 'Triple', '2024-02-30', '2024-03-01'),
        (3, 1, 'Triple', '2024-05-01', '2024-05-32')
      """);
      final question =
          await repository.create(1, draft) as VaccinationForecastQuestion;
      expect(question.unreadableCount, 2);
      expect(ids(question.entries), [1]);
      expect(
        await repository.create(1, draft, question.choose(1)),
        isA<VaccinationSaved>(),
      );
      expect((await rows('vaccinations')).length, 4);
    },
  );

  test('a trigger abort rolls back the application and link, then a retry saves once', () async {
    await seedCreateChoices();
    final duplicate =
        await repository.create(1, draft) as VaccinationDuplicateQuestion;
    final question = await repository.create(
      1,
      draft,
      duplicate.approve(),
    ) as VaccinationForecastQuestion;
    final decision = question.choose(1);
    final original = await rows('vaccinations');
    await db.customStatement("""
      CREATE TRIGGER abort_completion BEFORE INSERT ON vaccination_completions
      BEGIN SELECT RAISE(ABORT, 'reject completion'); END
      """);
    expect(
      await repository.create(1, draft, decision),
      isA<VaccinationStorageFailure>(),
    );
    expect(await rows('vaccinations'), original);
    expect(await rows('vaccination_completions'), isEmpty);
    await db.customStatement('DROP TRIGGER abort_completion');
    final saved =
        await repository.create(1, draft, decision) as VaccinationSaved;
    expect((await rows('vaccinations')).length, original.length + 1);
    expect(await rows('vaccination_completions'), [
      {'pet_id': 1, 'source_id': 1, 'actual_id': saved.id},
    ]);
  });

  Future<Vaccination> entry(int id) async =>
      (await repository.watchHistory(1).first).history.singleWhere(
        (entry) => entry.id == id,
      );

  Future<void> seedChain() => db.customStatement("""
    INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
    VALUES
      (1, 1, 'Triple', '2024-01-01', '2024-02-01', NULL),
      (2, 1, 'Triple', '2024-02-01', '2024-03-15', 'Nota'),
      (3, 1, 'Triple', '2024-03-01', NULL, NULL);
    INSERT INTO vaccination_completions (pet_id, source_id, actual_id)
    VALUES (1, 1, 2), (1, 2, 3)
    """);

  test(
    'edits both dates and clears notes without inserting or linking a dose',
    () async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
      VALUES (1, 1, 'Triple', '2024-01-01', '2024-02-01', 'Nota'),
             (2, 1, 'Triple', '2024-06-01', NULL, NULL)
      """);
      final original = await entry(1);
      const revised = VaccinationDraft(
        name: 'Triple',
        appliedOn: '2024-06-01',
        nextDueOn: '2024-07-01',
        notes: ' ',
      );
      final duplicate = await repository.update(
        1,
        original,
        revised,
      ) as VaccinationDuplicateQuestion;
      expect(ids(duplicate.entries), [2]);
      final saved = await repository.update(
        1,
        original,
        revised,
        duplicate.approve(),
      ) as VaccinationSaved;
      expect(saved.id, 1);
      final raw = await rows('vaccinations');
      expect(raw.length, 2);
      expect(raw.first['applied_on'], '2024-06-01');
      expect(raw.first['next_due_on'], '2024-07-01');
      expect(raw.first['notes'], isNull);
      expect(await rows('vaccination_completions'), isEmpty);

      expect(
        await repository.update(1, original, revised),
        isA<VaccinationConflict>(),
      );
      expect(
        await repository.update(2, original, revised),
        isA<VaccinationMissing>(),
      );
      final current = await entry(1);
      await db.customUpdate(
        'DELETE FROM vaccinations WHERE id = 1',
        updates: {db.vaccinations},
      );
      expect(
        await repository.update(1, current, revised),
        isA<VaccinationMissing>(),
      );
    },
  );

  test(
    'a compatible change keeps both links and updates the actual date',
    () async {
      await seedChain();
      final original = await entry(2);
      const revised = VaccinationDraft(
        name: ' triple ',
        appliedOn: '2024-02-03',
        nextDueOn: '2024-03-15',
      );
      final result = await repository.update(1, original, revised);
      expect(result, isA<VaccinationSaved>());
      expect((await rows('vaccination_completions')).length, 2);
      final current = await entry(2);
      expect(current.appliedOn, '2024-02-03');
      expect(current.notes, isNull);
    },
  );

  test(
    'confirms the two effects together and expires changed context',
    () async {
      await seedChain();
      final original = await entry(2);
      const revised = VaccinationDraft(name: 'Rabia', appliedOn: '2024-02-01');
      final before = await rows('vaccinations');
      final links = await rows('vaccination_completions');
      final question = await repository.update(
        1,
        original,
        revised,
      ) as VaccinationUnlinkQuestion;
      expect(
        question.effects
            .map((effect) => (effect.source.id, effect.actual.id))
            .toSet(),
        {(1, 2), (2, 3)},
      );
      expect(
        question.effects
            .singleWhere((effect) => effect.source.id == 1)
            .restoredDueOn,
        '2024-02-01',
      );
      expect(
        question.effects
            .singleWhere((effect) => effect.source.id == 2)
            .restoredDueOn,
        isNull,
      );
      // Closing the question without answering has no database effects.
      expect(await rows('vaccinations'), before);
      expect(await rows('vaccination_completions'), links);
      await db.customStatement(
        "UPDATE vaccinations SET notes = 'updated' WHERE id = 3",
      );
      final fresh = await repository.update(
        1,
        original,
        revised,
        question.confirm(),
      ) as VaccinationUnlinkQuestion;
      expect((await rows('vaccination_completions')).length, 2);
      expect(
        await repository.update(1, original, revised, fresh.confirm()),
        isA<VaccinationSaved>(),
      );
      final history = await repository.watchHistory(1).first;
      expect(ids(history.upcoming), [1]);
      expect(ids(history.history), [3, 2, 1]);
      expect(history.completions, isEmpty);
    },
  );

  test(
    'a rejected edit restores removed links and leaves the original intact',
    () async {
      await seedChain();
      final original = await entry(2);
      const revised = VaccinationDraft(name: 'Rabia', appliedOn: '2024-02-02');
      final question = await repository.update(
        1,
        original,
        revised,
      ) as VaccinationUnlinkQuestion;
      final before = await rows('vaccinations');
      final links = await rows('vaccination_completions');
      await db.customStatement("""
      CREATE TRIGGER ignore_edit BEFORE UPDATE ON vaccinations WHEN OLD.id = 2
      BEGIN SELECT RAISE(IGNORE); END
      """);
      expect(
        await repository.update(1, original, revised, question.confirm()),
        isA<VaccinationStorageFailure>(),
      );
      expect(await rows('vaccinations'), before);
      expect(await rows('vaccination_completions'), links);
    },
  );

  for (final (id, remaining, upcoming, links) in [
    (1, [3, 2], <int>[], [(2, 3)]),
    (2, [3, 1], [1], <(int, int)>[]),
    (3, [2, 1], [2], [(1, 2)]),
  ]) {
    test(
      'deletes only chain entry $id and restores the right forecast',
      () async {
        await seedChain();
        final original = await entry(id);
        final before = await rows('vaccination_completions');
        final question =
            await repository.delete(1, original) as VaccinationDeleteQuestion;
        expect(question.original.id, id);
        expect(await rows('vaccination_completions'), before);
        expect(
          await repository.delete(1, original, question.confirm()),
          isA<VaccinationDeleted>(),
        );
        final snapshot = await repository.watchHistory(1).first;
        expect(ids(snapshot.history), remaining);
        expect(ids(snapshot.upcoming), upcoming);
        expect(
          snapshot.completions.map((link) => (link.sourceId, link.actualId)),
          links,
        );
      },
    );
  }

  test(
    'asks before deleting the last entry and emits a genuinely empty history',
    () async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on)
      VALUES (1, 1, 'Triple', '2024-01-01'), (2, 2, 'Triple', '2024-01-01')
      """);
      final original = await entry(1);
      expect(await repository.delete(2, original), isA<VaccinationMissing>());
      final question =
          await repository.delete(1, original) as VaccinationDeleteQuestion;
      expect(question.effects, isEmpty);
      expect(
        await repository.delete(1, original, question.confirm()),
        isA<VaccinationDeleted>(),
      );
      final snapshot = await repository.watchHistory(1).first;
      expect(snapshot.history, isEmpty);
      expect(snapshot.unreadableCount, 0);
      expect((await rows('vaccinations')).single['pet_id'], 2);
    },
  );

  test('can delete the readable entry in a partial history', () async {
    await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on)
      VALUES (1, 1, 'Triple', '2024-02-29'), (2, 1, 'Rabia', '2024-02-30')
      """);
    final original = await entry(1);
    final before = await rows('vaccinations');
    final question =
        await repository.delete(1, original) as VaccinationDeleteQuestion;
    expect(question.unreadableCount, 1);
    expect(
      await repository.delete(1, original, question.confirm()),
      isA<VaccinationDeleted>(),
    );
    expect(await rows('vaccinations'), [before.last]);
    final history = await repository.watchHistory(1).first;
    expect(history.history, isEmpty);
    expect(history.unreadableCount, 1);
  });

  test('changed effects renew the question and an aborted deletion needs fresh consent', () async {
    await seedChain();
    final original = await entry(2);
    final old =
        await repository.delete(1, original) as VaccinationDeleteQuestion;
    await db.customStatement(
      "UPDATE vaccinations SET notes = 'new context' WHERE id = 3",
    );
    final question = await repository.delete(
      1,
      original,
      old.confirm(),
    ) as VaccinationDeleteQuestion;
    expect(
      question.effects
          .singleWhere((effect) => effect.actual.id == 3)
          .actual
          .notes,
      'new context',
    );
    final entries = await rows('vaccinations');
    final links = await rows('vaccination_completions');
    await db.customStatement("""
      CREATE TRIGGER abort_vaccination_delete BEFORE DELETE ON vaccinations
      WHEN OLD.id = 2
      BEGIN SELECT RAISE(ABORT, 'reject deletion'); END
      """);
    final consent = question.confirm();
    expect(
      await repository.delete(1, original, consent),
      isA<VaccinationStorageFailure>(),
    );
    expect(await rows('vaccinations'), entries);
    expect(await rows('vaccination_completions'), links);
    await db.customStatement('DROP TRIGGER abort_vaccination_delete');
    final retry = await repository.delete(
      1,
      original,
      consent,
    ) as VaccinationDeleteQuestion;
    expect(
      await repository.delete(1, original, retry.confirm()),
      isA<VaccinationDeleted>(),
    );
    expect(await entry(3), isA<Vaccination>());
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
