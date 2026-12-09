import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';

void main() {
  late AppDatabase database;
  late AppearanceRepository repository;
  final savedAt = DateTime.parse('2026-12-09T08:15:30.456-05:00');

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    repository = DriftAppearanceRepository(
      () async => database,
      now: () => savedAt,
    );
  });

  test('an empty table means no appearance choice has been saved', () async {
    expect(await repository.read(), isA<MissingAppearancePreference>());
    expect(await database.select(database.appearancePreference).get(), isEmpty);
  });

  const savedChoices = {
    'system': AppearanceChoice.system,
    'light': AppearanceChoice.light,
    'dark': AppearanceChoice.dark,
  };
  for (final MapEntry(key: mode, value: choice) in savedChoices.entries) {
    test('reads a saved $mode choice', () async {
      await database
          .into(database.appearancePreference)
          .insert(
            AppearancePreferenceCompanion.insert(
              mode: mode,
              updatedAtUtcMs: 123,
            ),
          );

      expect(
        await repository.read(),
        isA<SavedAppearancePreference>().having(
          (result) => result.choice,
          'choice',
          choice,
        ),
      );
    });
  }

  test(
    'reading an unknown choice twice preserves its value and timestamp',
    () async {
      final preferences = database.appearancePreference;
      await database
          .into(preferences)
          .insert(
            AppearancePreferenceCompanion.insert(
              mode: 'future-mode',
              updatedAtUtcMs: 456,
            ),
          );
      final original = await database.select(preferences).getSingle();

      expect(await repository.read(), isA<UnreadableAppearancePreference>());
      expect(await repository.read(), isA<UnreadableAppearancePreference>());
      expect(await database.select(preferences).getSingle(), original);
    },
  );

  test('a stored mode with an invalid SQLite type is unreadable', () async {
    await database.customStatement(
      "INSERT INTO appearance_preference (id, mode, updated_at_utc_ms) VALUES (1, X'FF', 789)",
    );
    expect(await repository.read(), isA<UnreadableAppearancePreference>());
    final row = await database
        .customSelect(
          'SELECT hex(mode) AS mode_hex, updated_at_utc_ms FROM appearance_preference',
        )
        .getSingle();
    expect(row.data, {'mode_hex': 'FF', 'updated_at_utc_ms': 789});
  });

  test(
    'a failed query remains distinct from a missing or unreadable value',
    () async {
      await database.customStatement('DROP TABLE appearance_preference');
      await expectLater(repository.read(), throwsA(isA<SqliteException>()));
    },
  );

  test('saving stores both the choice and UTC epoch milliseconds', () async {
    await repository.save(AppearanceChoice.light);

    final saved = await database
        .select(database.appearancePreference)
        .getSingle();
    expect(saved.id, 1);
    expect(saved.mode, 'light');
    expect(
      saved.updatedAtUtcMs,
      DateTime.utc(2026, 12, 9, 13, 15, 30, 456).millisecondsSinceEpoch,
    );
  });

  test('a failed save retains the previous choice and timestamp', () async {
    final preferences = database.appearancePreference;
    await database
        .into(preferences)
        .insert(
          AppearancePreferenceCompanion.insert(
            mode: 'light',
            updatedAtUtcMs: 123,
          ),
        );
    final previous = await database.select(preferences).getSingle();
    await database.customStatement('PRAGMA query_only = ON');

    await expectLater(
      repository.save(AppearanceChoice.dark),
      throwsA(isA<SqliteException>()),
    );
    expect(await database.select(preferences).getSingle(), previous);
  });

  test('explicit system replaces an unreadable preference after a successful retry', () async {
    final preferences = database.appearancePreference;
    await database
        .into(preferences)
        .insert(
          AppearancePreferenceCompanion.insert(
            mode: 'future-mode',
            updatedAtUtcMs: 456,
          ),
        );
    final previous = await database.select(preferences).getSingle();
    await database.customStatement('PRAGMA foreign_keys = ON');
    await database.customStatement(
      'CREATE TABLE parent (id INTEGER PRIMARY KEY)',
    );
    await database.customStatement('''
      CREATE TABLE child (
        parent_id INTEGER REFERENCES parent(id) DEFERRABLE INITIALLY DEFERRED
      )
    ''');
    await database.customStatement('''
      CREATE TRIGGER reject_preference_commit AFTER UPDATE ON appearance_preference
      BEGIN INSERT INTO child (parent_id) VALUES (1); END
    ''');

    await expectLater(
      repository.save(AppearanceChoice.system),
      throwsA(isA<SqliteException>()),
    );
    expect(await database.select(preferences).getSingle(), previous);
    expect(await repository.read(), isA<UnreadableAppearancePreference>());

    await database.customStatement('DROP TRIGGER reject_preference_commit');
    await repository.save(AppearanceChoice.system);
    final saved = await database.select(preferences).getSingle();
    expect(saved.id, 1);
    expect(saved.mode, 'system');
    expect(saved.updatedAtUtcMs, savedAt.millisecondsSinceEpoch);
  });
}
