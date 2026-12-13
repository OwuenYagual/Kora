import 'dart:async';

import 'package:characters/characters.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_repository.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_delete_controller.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_providers.dart';

void main() {
  late AppDatabase db;
  late _WaitingRepository repository;
  late ProviderContainer container;
  late VaccinationDeleteRoute route;
  late Vaccination original;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repository = _WaitingRepository(() async => db);
    container = ProviderContainer(
      overrides: [vaccinationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await db.customStatement("""
      INSERT INTO pets (id, name, species) VALUES (1, 'Luna', 'cat');
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES (1, 1, 'Triple', '2024-01-01', '2024-02-01'),
             (2, 1, 'Triple', '2024-02-02', NULL),
             (3, 1, 'Rabia', '2024-03-01', NULL);
      INSERT INTO vaccination_completions VALUES (1, 1, 2);
      """);
    route = VaccinationDeleteRoute(petId: 1, id: 2);
    original = (await repository.watchHistory(1).first).history.singleWhere(
      (entry) => entry.id == 2,
    );
  });

  VaccinationDeleteState state() =>
      container.read(vaccinationDeleteControllerProvider(route));

  VaccinationDeleteController open() {
    final provider = vaccinationDeleteControllerProvider(route);
    container.listen(provider, (_, _) {});
    return container.read(provider.notifier);
  }

  Future<int> count(String table) async =>
      (await db
              .customSelect('SELECT count(*) AS total FROM $table')
              .getSingle())
          .read<int>('total');

  test('opening and cancelling a question leaves both tables intact', () async {
    final controller = open();
    await controller.request(
      const Vaccination(
        id: 3,
        petId: 1,
        name: 'Rabia',
        appliedOn: '2024-03-01',
      ),
    );
    expect(repository.calls, 0);
    await controller.request(original);
    final question = state().result as VaccinationDeleteQuestion;
    expect(state().phase, VaccinationDeletePhase.confirming);
    expect(question.original.id, 2);
    expect(question.effects.single.restoredDueOn, '2024-02-01');
    expect(state().canLeave, isTrue);
    controller.cancel(question);
    await controller.confirm(question);
    expect(state().phase, VaccinationDeletePhase.idle);
    expect(repository.calls, 1);
    expect(await count('vaccinations'), 3);
    expect(await count('vaccination_completions'), 1);
  });

  test(
    'renews changed effects and publishes a single own-success transition',
    () async {
      final controller = open();
      final transitions = <VaccinationDeletePhase>[];
      container.listen(
        vaccinationDeleteControllerProvider(route),
        (_, next) => transitions.add(next.phase),
      );
      final detailMissing = Completer<void>();
      final detail = container.listen(
        vaccinationDetailProvider((petId: 1, id: 2)),
        (_, next) {
          if (next.hasValue &&
              next.value == null &&
              !detailMissing.isCompleted) {
            detailMissing.complete();
          }
        },
      );
      await container.read(vaccinationHistoryProvider(1).future);
      await controller.request(original);
      final stale = state().result as VaccinationDeleteQuestion;
      await db.customUpdate(
        "UPDATE vaccinations SET next_due_on = '2024-02-04' WHERE id = 1",
        updates: {db.vaccinations},
      );
      await controller.confirm(stale);
      final current = state().result as VaccinationDeleteQuestion;
      expect(current.effects.single.restoredDueOn, '2024-02-04');
      await controller.confirm(stale);
      expect(state().result, same(current));
      await controller.confirm(current);
      expect((state().result as VaccinationDeleted).id, 2);
      await controller.confirm(current);
      await controller.request(original);
      await detailMissing.future;
      expect(detail.read().requireValue, isNull);
      expect(
        transitions
            .where((phase) => phase == VaccinationDeletePhase.deleted)
            .length,
        1,
      );
      expect(await count('vaccinations'), 2);
    },
  );

  test(
    'external disappearance is distinct from a successful operation',
    () async {
      route = VaccinationDeleteRoute(petId: 1, id: 3);
      final controller = open();
      final target = (await repository.watchHistory(1).first).history
          .singleWhere((entry) => entry.id == 3);
      await controller.request(target);
      final question = state().result as VaccinationDeleteQuestion;
      expect(question.effects, isEmpty);
      await db.customUpdate(
        'DELETE FROM vaccinations WHERE id = 3',
        updates: {db.vaccinations},
      );
      await controller.confirm(question);
      expect(state().phase, VaccinationDeletePhase.missing);
      expect(state().result, isA<VaccinationMissing>());
      expect(state().canLeave, isTrue);
    },
  );

  test('a rollback keeps the detail in place and retry asks again', () async {
    final controller = open();
    await controller.request(original);
    final question = state().result as VaccinationDeleteQuestion;
    await db.customStatement("""
      CREATE TRIGGER reject_delete BEFORE DELETE ON vaccinations WHEN OLD.id = 2
      BEGIN SELECT RAISE(ABORT, 'reject delete'); END
      """);
    await controller.confirm(question);
    expect(state().phase, VaccinationDeletePhase.failed);
    expect(state().result, isA<VaccinationStorageFailure>());
    expect(state().canLeave, isTrue);
    expect(await count('vaccinations'), 3);
    expect(await count('vaccination_completions'), 1);
    await db.customStatement('DROP TRIGGER reject_delete');
    await controller.retry();
    final next = state().result as VaccinationDeleteQuestion;
    expect(next, isNot(same(question)));
    await controller.confirm(question);
    expect(state().result, same(next));
    expect(await count('vaccinations'), 3);
    await controller.confirm(next);
    expect(state().phase, VaccinationDeletePhase.deleted);
  });

  test(
    'second presses are ignored and a disposed route drops its completion',
    () async {
      final provider = vaccinationDeleteControllerProvider(route);
      final observed = <VaccinationDeleteState>[];
      final subscription = container.listen(
        provider,
        (_, next) => observed.add(next),
      );
      final controller = container.read(provider.notifier);
      final checkingGate = repository.gate = Completer<void>();
      final checking = controller.request(original);
      await controller.request(original);
      expect(repository.calls, 1);
      expect(state().phase, VaccinationDeletePhase.checking);
      expect(state().canLeave, isTrue);
      checkingGate.complete();
      await checking;

      final question = state().result as VaccinationDeleteQuestion;
      final deletingGate = repository.gate = Completer<void>();
      final pending = controller.confirm(question);
      expect(state().phase, VaccinationDeletePhase.deleting);
      expect(state().canLeave, isFalse);
      await controller.confirm(question);
      await controller.request(original);
      expect(repository.calls, 2);
      subscription.close();
      await container.pump();
      deletingGate.complete();
      await pending;
      expect(
        observed.where(
          (state) => state.phase == VaccinationDeletePhase.deleted,
        ),
        isEmpty,
      );
      open();
      expect(state().phase, VaccinationDeletePhase.idle);
      expect(await count('vaccinations'), 2);
    },
  );
}

class _WaitingRepository extends DriftVaccinationRepository {
  _WaitingRepository(Future<AppDatabase> Function() open)
    : super(open, countGraphemes: (text) => text.characters.length);

  Completer<void>? gate;
  int calls = 0;

  @override
  Future<VaccinationWriteResult> delete(
    int petId,
    Vaccination original, [
    VaccinationDecisions decisions = const VaccinationDecisions(),
  ]) async {
    calls++;
    await gate?.future;
    return super.delete(petId, original, decisions);
  }
}
