import 'dart:async';

import 'package:characters/characters.dart';
import 'package:drift/drift.dart' show TableUpdate;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/home/presentation/home_controller.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_providers.dart';

void main() {
  late AppDatabase db;
  late _CountingRepository repository;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<AppDatabase> open() async => db;
    repository = _CountingRepository(open);
    container = ProviderContainer(
      overrides: [
        vaccinationRepositoryProvider.overrideWithValue(repository),
        petRepositoryProvider.overrideWithValue(
          DriftPetRepository(
            open,
            countGraphemes: (text) => text.characters.length,
            localToday: DateTime.now,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await db.customStatement("""
      INSERT INTO pets (id, name, species) VALUES (1, 'Luna', 'cat'), (2, 'Luna', 'cat');
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on) VALUES
        (1, 1, 'Triple', '2024-01-01', '2024-03-01'),
        (2, 1, 'Triple', '2024-02-01', NULL),
        (3, 2, 'Rabia', '2024-01-01', '2024-04-01');
      """);
  });

  test(
    'home identities distinguish homonyms and update without opening histories',
    () async {
      final first = container.listen(vaccinationIdentityProvider(1), (_, _) {});
      final second = container.listen(
        vaccinationIdentityProvider(2),
        (_, _) {},
      );
      await container.read(homeControllerProvider.future);
      await container.pump();
      expect(first.read().requireValue?.ordinal, 1);
      expect(second.read().requireValue?.ordinal, 2);
      expect(repository.started, isEmpty);

      final updated = Completer<void>();
      container.listen(vaccinationIdentityProvider(1), (_, next) {
        if (next is AsyncData &&
            next.value?.ordinal == null &&
            !updated.isCompleted) {
          updated.complete();
        }
      });
      await db.customUpdate(
        "UPDATE pets SET name = 'Nora' WHERE id = 2",
        updates: {db.pets},
      );
      await updated.future;
      expect(first.read().requireValue?.ordinal, isNull);
      expect(second.read().requireValue?.ordinal, isNull);
      expect(repository.started, isEmpty);
    },
  );

  test(
    'detail and forecast share one subscription and observe the same link',
    () async {
      final detail = container.listen(
        vaccinationDetailProvider((petId: 1, id: 1)),
        (_, _) {},
      );
      final upcoming = container.listen(upcomingDosesProvider(1), (_, _) {});
      final absent = container.listen(
        vaccinationDetailProvider((petId: 1, id: 3)),
        (_, _) {},
      );
      final other = container.listen(upcomingDosesProvider(2), (_, _) {});
      await Future.wait(
        [
          1,
          2,
        ].map((id) => container.read(vaccinationHistoryProvider(id).future)),
      );
      await container.pump();
      expect(detail.read().requireValue?.application.id, 1);
      expect(upcoming.read().requireValue.entries.single.id, 1);
      expect(absent.read().requireValue, isNull);
      expect(other.read().requireValue.entries.single.id, 3);
      expect(repository.started, {1: 1, 2: 1});

      final linked = Completer<void>();
      container.listen(vaccinationDetailProvider((petId: 1, id: 1)), (_, next) {
        if (next.value?.completedBy?.id == 2 && !linked.isCompleted)
          linked.complete();
      });
      await db.customInsert(
        'INSERT INTO vaccination_completions VALUES (1, 1, 2)',
        updates: {db.vaccinationCompletions},
      );
      await linked.future;
      await container.pump();
      expect(detail.read().requireValue?.completedBy?.appliedOn, '2024-02-01');
      expect(upcoming.read().requireValue.entries, isEmpty);
      expect(other.read().requireValue.entries.single.id, 3);
      expect(repository.started, {1: 1, 2: 1});

      container.invalidate(vaccinationHistoryProvider(1));
      await container.read(vaccinationHistoryProvider(1).future);
      expect(repository.started, {1: 2, 2: 1});
    },
  );

  test(
    'a real query error clears both derived views until explicit retry',
    () async {
      final detail = container.listen(
        vaccinationDetailProvider((petId: 1, id: 1)),
        (_, _) {},
      );
      final upcoming = container.listen(upcomingDosesProvider(1), (_, _) {});
      await container.read(vaccinationHistoryProvider(1).future);
      expect(detail.read().requireValue?.application.id, 1);
      final failed = Completer<void>();
      container.listen(vaccinationHistoryProvider(1), (_, next) {
        if (next.hasError && !failed.isCompleted) failed.complete();
      });

      await db.customStatement(
        'ALTER TABLE vaccination_completions RENAME TO hidden_completions',
      );
      db.notifyUpdates({TableUpdate.onTable(db.vaccinationCompletions)});
      await failed.future;
      await container.pump();
      expect(detail.read().hasError, isTrue);
      expect(detail.read().hasValue, isFalse);
      expect(upcoming.read().hasError, isTrue);
      expect(upcoming.read().hasValue, isFalse);
      expect(repository.started, {1: 1});

      await db.customStatement(
        'ALTER TABLE hidden_completions RENAME TO vaccination_completions',
      );
      container.invalidate(vaccinationHistoryProvider(1));
      await container.read(vaccinationHistoryProvider(1).future);
      expect(detail.read().requireValue?.application.id, 1);
      expect(upcoming.read().requireValue.entries.single.id, 1);
      expect(repository.started, {1: 2});
    },
  );

  test(
    'closing all derived routes disposes the stream before later writes',
    () async {
      var updates = 0;
      final detail = container.listen(
        vaccinationDetailProvider((petId: 1, id: 1)),
        (_, _) => updates++,
      );
      final upcoming = container.listen(upcomingDosesProvider(1), (_, _) {});
      await container.read(vaccinationHistoryProvider(1).future);
      detail.close();
      upcoming.close();
      await container.pump();
      await repository.firstCancellation.future;
      final updatesBeforeWrite = updates;
      await db.customUpdate(
        "UPDATE vaccinations SET name = 'Revised' WHERE id = 1",
        updates: {db.vaccinations},
      );
      await container.pump();
      expect(updates, updatesBeforeWrite);
      expect(repository.started, {1: 1});

      final reopened = container.listen(
        vaccinationDetailProvider((petId: 1, id: 1)),
        (_, _) {},
      );
      await container.read(vaccinationHistoryProvider(1).future);
      expect(reopened.read().requireValue?.application.name, 'Revised');
      expect(repository.started, {1: 2});
    },
  );
}

class _CountingRepository extends DriftVaccinationRepository {
  _CountingRepository(Future<AppDatabase> Function() open)
    : super(open, countGraphemes: (text) => text.characters.length);

  final started = <int, int>{};
  final firstCancellation = Completer<void>();

  @override
  Stream<VaccinationSnapshot> watchHistory(int petId) async* {
    started.update(petId, (count) => count + 1, ifAbsent: () => 1);
    try {
      yield* super.watchHistory(petId);
    } finally {
      if (!firstCancellation.isCompleted) firstCancellation.complete();
    }
  }
}
