import 'dart:io';

import 'package:characters/characters.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination_draft.dart';
import 'package:kora/features/vaccinations/domain/vaccination_repository.dart';

void main() {
  test('notes, forecast and actual dates survive reopening SQLite', () async {
    final directory = await Directory.systemTemp.createTemp(
      'kora_vaccinations_',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File.fromUri(directory.uri.resolve('kora.sqlite'));
    DriftVaccinationRepository repository(AppDatabase db) =>
        DriftVaccinationRepository(
          () async => db,
          countGraphemes: (text) => text.characters.length,
          localToday: () => DateTime(2025, 2, 1),
        );

    final first = AppDatabase(NativeDatabase(file));
    final int sourceId;
    final int actualId;
    try {
      await first.customStatement(
        "INSERT INTO pets (id, name, species) VALUES (1, 'Luna', 'cat')",
      );
      final writer = repository(first);
      final source = await writer.create(
        1,
        const VaccinationDraft(
          name: 'Triple',
          appliedOn: '2024-06-01',
          nextDueOn: '2024-12-31',
          notes: ' Lote A ',
        ),
      ) as VaccinationSaved;
      sourceId = source.id;
      const actual = VaccinationDraft(
        name: 'Triple',
        appliedOn: '2025-01-02',
        notes: ' Refuerzo ',
      );
      final question =
          await writer.create(1, actual) as VaccinationForecastQuestion;
      final saved = await writer.create(
        1,
        actual,
        question.choose(sourceId),
      ) as VaccinationSaved;
      actualId = saved.id;
    } finally {
      await first.close();
    }

    final second = AppDatabase(NativeDatabase(file));
    try {
      final reader = repository(second);
      final history = await reader.watchHistory(1).first;
      final link = history.completions.single;
      expect((link.sourceId, link.actualId), (sourceId, actualId));
      final source = history.history.singleWhere(
        (entry) => entry.id == sourceId,
      );
      final actual = history.history.singleWhere(
        (entry) => entry.id == actualId,
      );
      expect(source.nextDueOn, '2024-12-31');
      expect(source.notes, 'Lote A');
      expect(actual.appliedOn, '2025-01-02');
      expect(actual.notes, 'Refuerzo');
      expect(history.upcoming, isEmpty);

      final question =
          await reader.delete(1, actual) as VaccinationDeleteQuestion;
      expect(
        await reader.delete(1, actual, question.confirm()),
        isA<VaccinationDeleted>(),
      );
    } finally {
      await second.close();
    }

    final third = AppDatabase(NativeDatabase(file));
    addTearDown(third.close);
    final restored = await repository(third).watchHistory(1).first;
    expect(restored.history.single.id, sourceId);
    expect(restored.completions, isEmpty);
    expect(restored.upcoming.single.nextDueOn, '2024-12-31');
  });
}
