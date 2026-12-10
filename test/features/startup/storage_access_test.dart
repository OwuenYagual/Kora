import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/core/storage/database_connection.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/features/startup/domain/storage_access.dart';

void main() {
  group('probe in an existing database', () {
    late AppDatabase db;
    late StorageAccess access;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      access = DriftStorageAccess(() async => db, releaseDatabase: db.close);
      addTearDown(db.close);
    });

    Future<int> probeBit() async =>
        (await db.select(db.storageProbe).getSingle()).probeBit;

    test('each confirmed check commits one change to the probe', () async {
      expect(await probeBit(), 0);
      expect(await access.check(), StorageAccessResult.confirmed);
      expect(await probeBit(), 1);
      expect(await access.check(), StorageAccessResult.confirmed);
      expect(await probeBit(), 0);
      expect(await db.select(db.appearancePreference).get(), isEmpty);
      expect(await db.customSelect('SELECT * FROM pets').get(), isEmpty);
    });

    test(
      'a read-only database can be read and retried without changing user data',
      () async {
        await db.customStatement(
          "INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (1, 'unknown', 123)",
        );
        final preference = await db.select(db.appearancePreference).getSingle();
        await db.customStatement("""
          INSERT INTO pets (name, species, photo_jpeg, thumbnail_jpeg)
          VALUES ('Luna', 'cat', X'FFD8', X'FFD9')
        """);
        final pet = await db.customSelect('SELECT * FROM pets').getSingle();
        await db.customStatement('PRAGMA query_only = ON');
        expect(await probeBit(), 0);
        expect(await access.check(), StorageAccessResult.writeUnavailable);
        expect(await probeBit(), 0);
        expect(
          await db.select(db.appearancePreference).getSingle(),
          preference,
        );
        expect(
          (await db.customSelect('SELECT * FROM pets').getSingle()).data,
          pet.data,
        );

        await db.customStatement('PRAGMA query_only = OFF');
        expect(await access.check(), StorageAccessResult.confirmed);
        expect(await probeBit(), 1);
        expect(
          await db.select(db.appearancePreference).getSingle(),
          preference,
        );
        expect(
          (await db.customSelect('SELECT * FROM pets').getSingle()).data,
          pet.data,
        );
      },
    );

    test('a missing probe row and a failed select are read failures', () async {
      await db.customStatement('DELETE FROM storage_probe');
      expect(await access.check(), StorageAccessResult.readUnavailable);
      expect(await db.select(db.storageProbe).get(), isEmpty);
      await db.customStatement('DROP TABLE storage_probe');
      expect(await access.check(), StorageAccessResult.readUnavailable);
    });

    test('an update affecting zero rows cannot confirm access', () async {
      await db.customStatement('''
      CREATE TRIGGER skip_probe BEFORE UPDATE ON storage_probe
      BEGIN SELECT RAISE(IGNORE); END
    ''');
      expect(await access.check(), StorageAccessResult.writeUnavailable);
      expect(await probeBit(), 0);
    });

    test(
      'a deferred constraint can reject the commit after a successful update',
      () async {
        await db.customStatement('PRAGMA foreign_keys = ON');
        await db.customStatement(
          'CREATE TABLE parent (id INTEGER PRIMARY KEY)',
        );
        await db.customStatement('''
      CREATE TABLE child (parent_id INTEGER REFERENCES parent(id) DEFERRABLE INITIALLY DEFERRED)
    ''');
        await db.customStatement('''
      CREATE TRIGGER reject_commit AFTER UPDATE ON storage_probe
      BEGIN INSERT INTO child (parent_id) VALUES (1); END
    ''');
        expect(await access.check(), StorageAccessResult.writeUnavailable);
        expect(await probeBit(), 0);
        expect(await db.customSelect('SELECT * FROM child').get(), isEmpty);
      },
    );
  });

  for (final pragma in ['query_only = ON', 'max_page_count = 1']) {
    test('a first creation blocked by $pragma is a write failure', () async {
      final fresh = AppDatabase(
        NativeDatabase.memory(
          setup: (sqlite) {
            sqlite.execute('PRAGMA $pragma');
          },
        ),
      );
      addTearDown(fresh.close);
      expect(
        await DriftStorageAccess(
          () async => fresh,
          releaseDatabase: fresh.close,
        ).check(),
        StorageAccessResult.writeUnavailable,
      );
    });
  }

  test(
    'read-only schema creation on a background connection is a write failure',
    () async {
      final directory = await Directory.systemTemp.createTemp('kora creation ');
      addTearDown(() => directory.delete(recursive: true));
      final file = File.fromUri(directory.uri.resolve('kora.sqlite'));
      final fresh = AppDatabase(
        NativeDatabase.createInBackground(
          file,
          setup: (sqlite) {
            sqlite.execute('PRAGMA query_only = ON');
          },
        ),
      );
      addTearDown(fresh.close);
      expect(
        await DriftStorageAccess(
          () async => fresh,
          releaseDatabase: fresh.close,
        ).check(),
        StorageAccessResult.writeUnavailable,
      );
    },
  );

  test('a corrupt file fails to open through the session provider', () async {
    final directory = await Directory.systemTemp.createTemp('kora access ');
    addTearDown(() => directory.delete(recursive: true));
    final file = File.fromUri(directory.uri.resolve('kora.sqlite'));
    final bytes = List<int>.generate(256, (i) => i);
    await file.writeAsBytes(bytes);
    final session = DatabaseSession(supportDirectory: () async => directory);
    final container = ProviderContainer(
      overrides: [databaseSessionProvider.overrideWithValue(session)],
    );
    addTearDown(container.dispose);
    addTearDown(session.close);
    expect(
      await container.read(storageAccessProvider).check(),
      StorageAccessResult.readUnavailable,
    );
    expect(await file.readAsBytes(), bytes);
  });
}
