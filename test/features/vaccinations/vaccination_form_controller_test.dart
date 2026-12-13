import 'dart:async';

import 'package:characters/characters.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_draft.dart';
import 'package:kora/features/vaccinations/domain/vaccination_repository.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_form_controller.dart';

void main() {
  late AppDatabase db;
  late _WaitingRepository repository;
  late ProviderContainer container;
  const input = VaccinationDraft(name: 'Triple', appliedOn: '2024-04-01');

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repository = _WaitingRepository(() async => db);
    container = ProviderContainer(
      overrides: [vaccinationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await db.customStatement(
      "INSERT INTO pets (id, name, species) VALUES (1, 'Luna', 'cat')",
    );
  });

  VaccinationFormController open(VaccinationFormRoute route) {
    final provider = vaccinationFormControllerProvider(route);
    container.listen(provider, (_, _) {});
    return container.read(provider.notifier);
  }

  VaccinationFormState state(VaccinationFormRoute route) =>
      container.read(vaccinationFormControllerProvider(route));

  Future<void> seed({bool linked = false}) async {
    await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
      VALUES (1, 1, 'Triple', '2024-02-01', '2024-04-10', 'Nota'),
             (2, 1, 'Triple', '2024-04-01', NULL, NULL)
      """);
    if (linked) {
      await db.customStatement(
        'INSERT INTO vaccination_completions VALUES (1, 1, 2)',
      );
    }
  }

  Future<int> count(String table) async =>
      (await db
              .customSelect('SELECT count(*) AS total FROM $table')
              .getSingle())
          .read<int>('total');

  Future<Vaccination> original(int id) async =>
      (await repository.watchHistory(1).first).history.singleWhere(
        (entry) => entry.id == id,
      );

  test(
    'creation and edit routes hold independent drafts and validation',
    () async {
      await seed();
      final create = VaccinationFormRoute(petId: 1);
      final other = VaccinationFormRoute(petId: 1);
      final edit = VaccinationFormRoute(petId: 1, original: await original(1));
      final creating = open(create);
      open(other);
      final editing = open(edit);
      expect(state(edit).draft.notes, 'Nota');
      expect(state(edit).isDirty, isFalse);

      creating.changeDraft(
        const VaccinationDraft(name: '  ', appliedOn: '2024-02-30'),
      );
      await creating.save();
      final errors = (state(create).result as VaccinationInvalid).errors;
      expect(errors.name, VaccinationFieldError.required);
      expect(errors.appliedOn, VaccinationFieldError.invalidDate);
      expect(state(create).draft.name, '  ');
      expect(state(create).canLeave, isTrue);
      expect(state(create).isDirty, isTrue);
      expect(state(other).draft.name, isEmpty);

      editing.changeDraft(
        const VaccinationDraft(name: 'Triple', appliedOn: '2024-02-01'),
      );
      await editing.save();
      expect((state(edit).result as VaccinationSaved).id, 1);
      expect(state(edit).isDirty, isFalse);
      expect(await count('vaccinations'), 2);
    },
  );

  for (final choose in [false, true]) {
    test(
      'review a duplicate then ${choose ? 'choose' : 'skip'} a forecast once',
      () async {
        await seed();
        final route = VaccinationFormRoute(petId: 1);
        final controller = open(route);
        final transitions = <VaccinationWriteResult>[];
        container.listen(vaccinationFormControllerProvider(route), (
          previous,
          next,
        ) {
          if (next.result != null && next.result != previous?.result)
            transitions.add(next.result!);
        });
        controller.changeDraft(input);
        await controller.save();
        final old = state(route).result as VaccinationDuplicateQuestion;
        controller.review(old);
        expect(state(route).result, isNull);
        expect(state(route).draft, same(input));
        await controller.saveAnyway(old);
        expect(state(route).result, isNull);
        await controller.save();
        await controller.saveAnyway(
          state(route).result as VaccinationDuplicateQuestion,
        );
        final question = state(route).result as VaccinationForecastQuestion;
        if (choose) {
          await controller.chooseForecast(question, 1);
        } else {
          await controller.skipForecast(question);
        }
        await controller.save();
        await controller.skipForecast(question);
        expect(transitions.whereType<VaccinationSaved>().length, 1);
        expect(await count('vaccinations'), 3);
        expect(await count('vaccination_completions'), choose ? 1 : 0);
      },
    );
  }

  test(
    'cancel unlinking and invalidate old answers when a field changes',
    () async {
      await seed(linked: true);
      final route = VaccinationFormRoute(petId: 1, original: await original(1));
      final controller = open(route);
      const revised = VaccinationDraft(name: 'Rabia', appliedOn: '2024-02-01');
      controller.changeDraft(revised);
      await controller.save();
      final first = state(route).result as VaccinationUnlinkQuestion;
      controller.review(first);
      expect(state(route).draft, same(revised));
      expect(await count('vaccination_completions'), 1);
      await controller.save();
      final second = state(route).result as VaccinationUnlinkQuestion;
      await controller.confirmUnlink(first);
      expect(state(route).result, same(second));
      controller.changeDraft(
        const VaccinationDraft(name: 'Rabia', appliedOn: '2024-02-02'),
      );
      await controller.confirmUnlink(second);
      expect(state(route).result, isNull);
      expect(await count('vaccination_completions'), 1);
    },
  );

  test(
    'a failed write keeps the draft and a retry revalidates its decisions',
    () async {
      await seed();
      await db.customStatement("""
      CREATE TRIGGER reject_link BEFORE INSERT ON vaccination_completions
      BEGIN SELECT RAISE(ABORT, 'reject link'); END
      """);
      final route = VaccinationFormRoute(petId: 1);
      final controller = open(route);
      controller.changeDraft(input);
      await controller.save();
      await controller.saveAnyway(
        state(route).result as VaccinationDuplicateQuestion,
      );
      await controller.chooseForecast(
        state(route).result as VaccinationForecastQuestion,
        1,
      );
      expect(state(route).result, isA<VaccinationStorageFailure>());
      expect(state(route).draft, same(input));
      expect(state(route).isDirty, isTrue);
      expect(await count('vaccinations'), 2);

      controller.changeDraft(
        const VaccinationDraft(
          name: 'Triple',
          appliedOn: '2024-04-01',
          notes: 'Nueva',
        ),
      );
      await controller.save();
      expect(state(route).result, isA<VaccinationDuplicateQuestion>());
      await controller.saveAnyway(
        state(route).result as VaccinationDuplicateQuestion,
      );
      await controller.chooseForecast(
        state(route).result as VaccinationForecastQuestion,
        1,
      );
      expect(state(route).result, isA<VaccinationStorageFailure>());
      await db.customStatement('DROP TRIGGER reject_link');
      await controller.save();
      expect(state(route).result, isA<VaccinationSaved>());
      expect(await count('vaccinations'), 3);
      expect(await count('vaccination_completions'), 1);
    },
  );

  test(
    'a changed original requires review and preserves the edited draft',
    () async {
      await seed();
      final route = VaccinationFormRoute(petId: 1, original: await original(1));
      final controller = open(route);
      const edited = VaccinationDraft(name: 'Nueva', appliedOn: '2024-02-01');
      controller.changeDraft(edited);
      await db.customStatement(
        "UPDATE vaccinations SET notes = 'otra edición' WHERE id = 1",
      );
      await controller.save();
      final conflict = state(route).result as VaccinationConflict;
      expect(state(route).draft, same(edited));
      expect(conflict.current?.notes, 'otra edición');
      await controller.save();
      expect(state(route).result, same(conflict));
      controller.reviewConflict(conflict);
      expect(state(route).original?.notes, 'otra edición');
      expect(state(route).draft, same(edited));
      await controller.save();
      expect(state(route).result, isA<VaccinationSaved>());
    },
  );

  test(
    'blocks double submission and discards the result of a closed route',
    () async {
      final route = VaccinationFormRoute(petId: 1);
      final provider = vaccinationFormControllerProvider(route);
      final observed = <VaccinationFormState>[];
      final subscription = container.listen(
        provider,
        (_, next) => observed.add(next),
      );
      final controller = container.read(provider.notifier);
      final gate = repository.gate = Completer<void>();
      controller.changeDraft(input);
      final pending = controller.save();
      expect(state(route).isSaving, isTrue);
      expect(state(route).canLeave, isFalse);
      await controller.save();
      controller.changeDraft(const VaccinationDraft(name: 'Ignored'));
      expect(state(route).draft, same(input));
      expect(repository.createCalls, 1);
      subscription.close();
      await container.pump();
      gate.complete();
      await pending;
      expect(
        observed.where((state) => state.result is VaccinationSaved),
        isEmpty,
      );
      open(route);
      expect(state(route).draft.name, isEmpty);
      expect(await count('vaccinations'), 1);
    },
  );
}

class _WaitingRepository extends DriftVaccinationRepository {
  _WaitingRepository(Future<AppDatabase> Function() open)
    : super(
        open,
        countGraphemes: (text) => text.characters.length,
        localToday: () => DateTime(2024, 10, 1),
      );

  Completer<void>? gate;
  int createCalls = 0;

  @override
  Future<VaccinationWriteResult> create(
    int petId,
    VaccinationDraft draft, [
    VaccinationDecisions decisions = const VaccinationDecisions(),
  ]) async {
    createCalls++;
    await gate?.future;
    return super.create(petId, draft, decisions);
  }
}
