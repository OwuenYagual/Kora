import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';

void main() {
  late AppDatabase database;
  late AppearanceRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    repository = DriftAppearanceRepository(() async => database);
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
}
