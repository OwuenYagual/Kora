import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/pets/domain/pet_draft.dart';
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';

void main() {
  DriftPetRepository using(AppDatabase database) => DriftPetRepository(
    () async => database,
    countGraphemes: (text) => text.characters.length,
    localToday: () => DateTime(2024, 3, 1),
  );

  PetPhoto photo(int marker) => PetPhoto(
    photoJpeg: Uint8List.fromList([255, 216, marker, 255, 217]),
    thumbnailJpeg: Uint8List.fromList([255, 216, marker, 217]),
  );

  Future<int> save(PetRepository repository, PetDraft draft) async {
    final result = await repository.create(draft);
    return (result as PetWriteSuccess).id;
  }

  StreamIterator<T> observe<T>(Stream<T> stream) {
    final iterator = StreamIterator(stream);
    addTearDown(iterator.cancel);
    return iterator;
  }

  Future<T> next<T>(StreamIterator<T> iterator) async {
    expect(await iterator.moveNext(), isTrue);
    return iterator.current;
  }

  group('with SQLite in memory', () {
    late AppDatabase db;
    late PetRepository repository;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      repository = using(db);
    });

    test('list and detail observe committed writes with a stable ID', () async {
      final list = observe(repository.watchList());
      final empty = await next(list);
      expect(empty.entries, isEmpty);
      expect(empty.unreadableCount, 0);

      final initialPhoto = photo(1);
      final id = await save(
        repository,
        PetDraft(
          name: ' Luna ',
          species: PetSpecies.cat,
          photoChange: ReplacePetPhoto(initialPhoto),
        ),
      );
      final firstList = await next(list);
      expect(firstList.entries.single.summary.id, id);
      expect(firstList.entries.single.summary.name, 'Luna');
      expect(
        firstList.entries.single.summary.thumbnailJpeg,
        initialPhoto.thumbnailJpeg,
      );
      final detail = observe(repository.watchById(id));
      final initial = (await next(detail) as PetDetailFound).profile;
      expect(initial.id, id);
      expect(initial.photo?.photoJpeg, initialPhoto.photoJpeg);

      final replacement = photo(2);
      final edited = PetDraft.fromProfile(initial).copyWith(
        name: 'Nora',
        species: () => PetSpecies.other,
        otherSpecies: ' Rabbit ',
        breed: ' Lionhead ',
        sex: () => PetSex.female,
        birthDate: '2024-02-29',
        photoChange: ReplacePetPhoto(replacement),
      );
      expect(
        await repository.update(id, edited),
        isA<PetWriteSuccess>().having((result) => result.id, 'id', id),
      );
      final summary = (await next(list)).entries.single.summary;
      expect(summary.id, id);
      expect(summary.name, 'Nora');
      expect(summary.species, PetSpecies.other);
      expect(summary.otherSpecies, 'Rabbit');
      expect(summary.thumbnailJpeg, replacement.thumbnailJpeg);
      final profile = (await next(detail) as PetDetailFound).profile;
      expect(profile.id, id);
      expect(profile.name, 'Nora');
      expect(profile.otherSpecies, 'Rabbit');
      expect(profile.breed, 'Lionhead');
      expect(profile.sex, PetSex.female);
      expect(profile.birthDate, '2024-02-29');
      expect(profile.photo?.photoJpeg, replacement.photoJpeg);
      expect(profile.photo?.thumbnailJpeg, replacement.thumbnailJpeg);

      await repository.update(
        id,
        PetDraft.fromProfile(initial).copyWith(name: 'Nora II'),
      );
      final kept = (await next(detail) as PetDetailFound).profile;
      expect(kept.name, 'Nora II');
      expect(kept.photo?.photoJpeg, replacement.photoJpeg);
      expect(kept.photo?.thumbnailJpeg, replacement.thumbnailJpeg);

      await repository.update(
        id,
        PetDraft.fromProfile(kept)
            .copyWith(photoChange: const RemovePetPhoto()),
      );
      final removed = (await next(detail) as PetDetailFound).profile;
      expect(removed.photo, isNull);
    });

    test(
      'validates before inserting or updating and preserves input',
      () async {
        final id = await save(
          repository,
          const PetDraft(name: 'Luna', species: PetSpecies.cat),
        );
        const invalid = PetDraft(name: '  ', species: PetSpecies.other);
        for (final result in [
          await repository.create(invalid),
          await repository.update(id, invalid),
        ]) {
          expect(result, isA<PetWriteInvalid>());
          final validation = (result as PetWriteInvalid).validation;
          expect(validation.draft, same(invalid));
          expect(validation.errors, {
            PetDraftField.name: PetDraftError.missing,
            PetDraftField.otherSpecies: PetDraftError.missing,
          });
        }
        final snapshot = await repository.watchList().first;
        expect(snapshot.entries.single.summary.name, 'Luna');
      },
    );

    test('a failed commit preserves the entire previous version', () async {
      final originalPhoto = photo(1);
      final id = await save(
        repository,
        PetDraft(
          name: 'Luna',
          species: PetSpecies.cat,
          breed: 'Siamese',
          photoChange: ReplacePetPhoto(originalPhoto),
        ),
      );
      await db.customStatement('PRAGMA foreign_keys = ON');
      await db.customStatement('CREATE TABLE parent (id INTEGER PRIMARY KEY)');
      await db.customStatement('''
        CREATE TABLE child (
          parent_id INTEGER REFERENCES parent(id) DEFERRABLE INITIALLY DEFERRED
        )
      ''');
      await db.customStatement('''
        CREATE TRIGGER reject_pet_commit AFTER UPDATE ON pets
        BEGIN INSERT INTO child (parent_id) VALUES (1); END
      ''');

      final before = await db.customSelect('SELECT * FROM pets').getSingle();
      final initial =
          (await repository.watchById(id).first as PetDetailFound).profile;
      final edited = PetDraft.fromProfile(initial).copyWith(
        name: 'Nora',
        breed: '',
        photoChange: ReplacePetPhoto(photo(2)),
      );
      expect(
        await repository.update(id, edited),
        isA<PetWriteFailure>().having(
          (result) => result.reason,
          'reason',
          PetWriteFailureReason.storage,
        ),
      );
      final after = await db.customSelect('SELECT * FROM pets').getSingle();
      expect(after.data, before.data);
      expect(await db.customSelect('SELECT * FROM child').get(), isEmpty);
      final snapshot = await repository.watchList().first;
      expect(snapshot.entries.single.summary.name, 'Luna');
      expect(
        snapshot.entries.single.summary.thumbnailJpeg,
        originalPhoto.thumbnailJpeg,
      );

      await db.customStatement('DROP TRIGGER reject_pet_commit');
      expect(await repository.update(id, edited), isA<PetWriteSuccess>());
      final saved =
          (await repository.watchById(id).first as PetDetailFound).profile;
      expect(saved.name, 'Nora');
      expect(saved.breed, isNull);
      expect(saved.photo?.photoJpeg, photo(2).photoJpeg);
    });

    test('a missing ID stays missing when an update is attempted', () async {
      const id = 99;
      final detail = await repository.watchById(id).first;
      expect(detail, isA<PetDetailMissing>());
      expect(
        await repository.update(
          id,
          const PetDraft(name: 'Luna', species: PetSpecies.cat),
        ),
        isA<PetWriteFailure>().having(
          (result) => result.reason,
          'reason',
          PetWriteFailureReason.missing,
        ),
      );
      expect((await repository.watchList().first).entries, isEmpty);
    });

    test('isolates unreadable rows and keeps their stored data', () async {
      final readable = await save(
        repository,
        const PetDraft(name: 'Luna', species: PetSpecies.cat),
      );
      await db.customStatement('PRAGMA ignore_check_constraints = ON');
      await db.customStatement(
        "INSERT INTO pets (name, species) VALUES ('Nora', 'unknown')",
      );
      await db.customStatement(
        "INSERT INTO pets (name, species, thumbnail_jpeg) "
        "VALUES ('Bruno', 'dog', 'unreadable')",
      );
      final rows = await db
          .customSelect('SELECT * FROM pets ORDER BY id')
          .get();
      final snapshot = await repository.watchList().first;
      expect(snapshot.entries.single.summary.id, readable);
      expect(snapshot.unreadableCount, 2);
      for (final row in rows.skip(1)) {
        expect(
          await repository.watchById(row.read<int>('id')).first,
          isA<PetDetailUnreadable>(),
        );
      }
      expect(
        (await db.customSelect('SELECT * FROM pets ORDER BY id').get()).map(
          (row) => row.data,
        ),
        rows.map((row) => row.data),
      );

      await (db.delete(
        db.pets,
      )..where((table) => table.id.equals(readable))).go();
      final unreadable = await repository.watchList().first;
      expect(unreadable.entries, isEmpty);
      expect(unreadable.unreadableCount, 2);
    });

    test('a bad full photo can fail detail without failing the list', () async {
      await db.customStatement('PRAGMA ignore_check_constraints = ON');
      await db.customStatement(
        "INSERT INTO pets (name, species, photo_jpeg, thumbnail_jpeg) "
        "VALUES ('Luna', 'cat', 'unreadable', X'AB')",
      );
      final snapshot = await repository.watchList().first;
      final summary = snapshot.entries.single.summary;
      expect(summary.thumbnailJpeg, [0xAB]);
      expect(snapshot.unreadableCount, 0);
      expect(
        await repository.watchById(summary.id).first,
        isA<PetDetailUnreadable>(),
      );
    });

    test('a previously valid birth date survives a clock change', () async {
      final id = await save(
        repository,
        const PetDraft(
          name: 'Luna',
          species: PetSpecies.cat,
          birthDate: '2024-03-01',
        ),
      );
      final earlier = DriftPetRepository(
        () async => db,
        countGraphemes: (text) => text.characters.length,
        localToday: () => DateTime(2024, 2, 29),
      );
      final profile =
          (await earlier.watchById(id).first as PetDetailFound).profile;
      expect(profile.birthDate, '2024-03-01');
    });

    test('a failed query reaches both streams as an error', () async {
      await db.customStatement('DROP TABLE pets');
      await expectLater(
        repository.watchList(),
        emitsError(isA<SqliteException>()),
      );
      await expectLater(
        repository.watchById(1),
        emitsError(isA<SqliteException>()),
      );
    });

    test('sorts Spanish names and recalculates accessible ordinals', () async {
      Future<int> add(String name, PetSpecies species, [String other = '']) =>
          save(
            repository,
            PetDraft(name: name, species: species, otherSpecies: other),
          );

      final nino = await add('Nino', PetSpecies.cat);
      final enye = await add('Niña', PetSpecies.dog);
      final uppercase = await add('NÍNA', PetSpecies.cat);
      final decomposed = await add('ni\u0301na', PetSpecies.other, 'GÁTO');
      final dog = await add('Nina', PetSpecies.dog);
      final cat = await add('Nina', PetSpecies.cat);
      final decomposedEnye = await add('Nin\u0303a', PetSpecies.dog);
      final oso = await add('Oso', PetSpecies.dog);

      final list = observe(repository.watchList());
      final before = await next(list);
      expect(before.entries.map((entry) => entry.summary.id), [
        uppercase,
        decomposed,
        dog,
        cat,
        nino,
        enye,
        decomposedEnye,
        oso,
      ]);
      expect(before.entries.map((entry) => entry.summary.name), [
        'NÍNA',
        'ni\u0301na',
        'Nina',
        'Nina',
        'Nino',
        'Niña',
        'Nin\u0303a',
        'Oso',
      ]);
      expect(before.entries.map((entry) => entry.ordinal), [
        1,
        2,
        null,
        3,
        null,
        1,
        2,
        null,
      ]);
      expect(before.entries.map((entry) => entry.groupSize), [
        3,
        3,
        1,
        3,
        1,
        2,
        2,
        1,
      ]);

      final profile =
          (await repository.watchById(uppercase).first as PetDetailFound)
              .profile;
      expect(
        await repository.update(
          uppercase,
          PetDraft.fromProfile(profile).copyWith(name: 'Oso'),
        ),
        isA<PetWriteSuccess>(),
      );
      final after = await next(list);
      expect(after.entries.map((entry) => entry.summary.id), [
        decomposed,
        dog,
        cat,
        nino,
        enye,
        decomposedEnye,
        uppercase,
        oso,
      ]);
      expect(after.entries.map((entry) => entry.ordinal), [
        1,
        null,
        2,
        null,
        1,
        2,
        null,
        null,
      ]);
      expect(after.entries.map((entry) => entry.groupSize), [
        2,
        1,
        2,
        1,
        2,
        2,
        1,
        1,
      ]);
    });
  });

  test(
    'a confirmed photo survives reopening after its original is deleted',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'kora_pet_photo_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File.fromUri(directory.uri.resolve('kora.sqlite'));
      final original = File.fromUri(directory.uri.resolve('gallery.jpg'));
      final sourcePhoto = photo(1);
      await original.writeAsBytes(sourcePhoto.photoJpeg);

      final database = AppDatabase(NativeDatabase(file));
      final int id;
      try {
        id = await save(
          using(database),
          PetDraft(
            name: 'Luna',
            species: PetSpecies.cat,
            photoChange: ReplacePetPhoto(
              PetPhoto(
                photoJpeg: await original.readAsBytes(),
                thumbnailJpeg: sourcePhoto.thumbnailJpeg,
              ),
            ),
          ),
        );
      } finally {
        await database.close();
      }
      await original.delete();

      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final repository = using(reopened);
      final detail =
          (await repository.watchById(id).first as PetDetailFound).profile;
      expect(detail.photo?.photoJpeg, sourcePhoto.photoJpeg);
      expect(detail.photo?.thumbnailJpeg, sourcePhoto.thumbnailJpeg);
      final list = await repository.watchList().first;
      expect(
        list.entries.single.summary.thumbnailJpeg,
        sourcePhoto.thumbnailJpeg,
      );
    },
  );
}
