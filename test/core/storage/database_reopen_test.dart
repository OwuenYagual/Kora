import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/core/storage/database_connection.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';

void main() {
  late Directory directory;
  late File file;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('kora session ');
    file = File.fromUri(directory.uri.resolve('kora.sqlite'));
  });

  tearDown(() => directory.delete(recursive: true));

  DatabaseSession newSession() {
    final session = DatabaseSession(supportDirectory: () async => directory);
    addTearDown(session.close);
    return session;
  }

  test('the root container owns the session until disposal', () async {
    final container = ProviderContainer();
    final session = container.read(databaseSessionProvider);
    expect(container.read(databaseSessionProvider), same(session));
    container.dispose();
    await expectLater(session.open(), throwsStateError);
  });

  test(
    'one session shares a connection and the next reopens its data',
    () async {
      final first = newSession();
      final opening = first.open();
      final concurrent = first.open();
      final db = await opening;
      expect(await _foreignKeys(db), 1);
      expect(await concurrent, same(db));
      expect(await first.open(), same(db));
      expect(await file.exists(), isTrue);
      final repository = DriftAppearanceRepository(
        first.open,
        now: () => DateTime.fromMillisecondsSinceEpoch(123, isUtc: true),
      );
      await repository.save(AppearanceChoice.dark);
      await first.close();
      await expectLater(first.open(), throwsStateError);
      await expectLater(db.customSelect('SELECT 1').get(), throwsA(anything));

      final next = newSession();
      final reopened = await next.open();
      expect(await _foreignKeys(reopened), 1);
      expect(
        await DriftAppearanceRepository(next.open).read(),
        isA<SavedAppearancePreference>().having(
          (preference) => preference.choice,
          'choice',
          AppearanceChoice.dark,
        ),
      );
      final row = await reopened
          .customSelect('SELECT * FROM appearance_preference')
          .getSingle();
      expect(row.data, {'id': 1, 'mode': 'dark', 'updated_at_utc_ms': 123});
    },
  );

  test('closing during directory lookup does not create a database', () async {
    final lookup = Completer<Directory>();
    final session = DatabaseSession(supportDirectory: () => lookup.future);
    final opening = expectLater(session.open(), throwsStateError);
    final closing = session.close();
    lookup.complete(directory);
    await opening;
    await closing;
    expect(await file.exists(), isFalse);
  });

  test(
    'release closes the old connection and keeps the session reusable',
    () async {
      final session = newSession();
      final first = await session.open();
      await first.customStatement('UPDATE storage_probe SET probe_bit = 1');

      final releasing = session.release();
      final reopening = session.open();
      await releasing;
      final second = await reopening;
      expect(second, isNot(same(first)));
      await expectLater(
        first.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      expect(
        (await second.select(second.storageProbe).getSingle()).probeBit,
        1,
      );
      expect(await session.open(), same(second));
    },
  );

  test(
    'an invalid file is preserved and an open failure can be retried',
    () async {
      final original = List<int>.generate(256, (i) => i);
      await file.writeAsBytes(original);
      final session = newSession();
      await expectLater(session.open(), throwsA(anything));
      expect(await file.readAsBytes(), original);

      // Move the invalid file aside to simulate recovery before an explicit retry.
      await file.rename('${file.path}.original');
      final recovered = await session.open();
      expect(
        (await recovered.select(recovered.storageProbe).getSingle()).probeBit,
        0,
      );
    },
  );

  test(
    'a newer version is preserved even if its tables look familiar',
    () async {
      final first = newSession();
      final db = await first.open();
      await db.customStatement(
        "INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (1, 'dark', 456)",
      );
      await db.customStatement('PRAGMA user_version = 4');
      await first.close();

      final original = await file.readAsBytes();
      await expectLater(newSession().open(), throwsA(anything));
      expect(await file.readAsBytes(), original);
    },
  );

  for (final version in [0, 1, 2]) {
    test(
      'an unrecognized SQLite schema at version $version is preserved',
      () async {
        final foreign = AppDatabase(
          NativeDatabase(file, enableMigrations: false),
        );
        try {
          await foreign.customStatement('CREATE TABLE unrelated (value TEXT)');
          await foreign.customStatement(
            "INSERT INTO unrelated VALUES ('preserve me')",
          );
          await foreign.customStatement('PRAGMA user_version = $version');
        } finally {
          await foreign.close();
        }
        final original = await file.readAsBytes();
        await expectLater(newSession().open(), throwsA(anything));
        expect(await file.readAsBytes(), original);
      },
    );
  }

  test('an existing empty file is not initialized as a new database', () async {
    await file.create();
    await expectLater(newSession().open(), throwsA(anything));
    expect(await file.readAsBytes(), isEmpty);
  });
}

Future<int> _foreignKeys(AppDatabase database) async =>
    (await database.customSelect('PRAGMA foreign_keys').getSingle()).read<int>(
      'foreign_keys',
    );
