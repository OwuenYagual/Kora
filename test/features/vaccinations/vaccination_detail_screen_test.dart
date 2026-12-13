import 'dart:async';

import 'package:drift/drift.dart' show TableUpdate;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_rules.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_detail_screen.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_providers.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _delete = 'Eliminar vacuna';
const _confirm = 'Eliminar';
const _retry = 'Reintentar';
const _missing = 'No se encontró la aplicación';

void main() {
  late AppDatabase db;
  late DriftVaccinationRepository repository;
  late GlobalKey<NavigatorState> navigator;
  late Completer<void>? pauseOpen;
  late List<int?> returned;
  late List<Vaccination> edited;
  late int opens;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    navigator = GlobalKey<NavigatorState>();
    pauseOpen = null;
    returned = [];
    edited = [];
    opens = 0;
    repository = DriftVaccinationRepository(() async {
      opens++;
      await pauseOpen?.future;
      return db;
    }, countGraphemes: (value) => value.characters.length);
    await db.customStatement("""
      INSERT INTO pets (id, name, species) VALUES (1, 'Luna', 'cat');
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
      VALUES (1, 1, 'Triple', '2024-01-01', '2024-02-01', NULL),
             (2, 1, 'Triple', '2024-02-03', '2024-03-01', 'Nota anterior'),
             (3, 1, 'Triple', '2024-02-03', NULL, 'Observación guardada'),
             (4, 1, 'Triple', '2024-03-04', NULL, NULL);
      INSERT INTO vaccination_completions VALUES (1, 1, 2), (1, 2, 4);
      """);
  });

  Future<void> mount(
    WidgetTester tester, {
    int id = 2,
    Stream<VaccinationSnapshot> Function()? history,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vaccinationRepositoryProvider.overrideWithValue(repository),
          vaccinationIdentityProvider(1).overrideWithValue(
            AsyncData(
              PetListEntry(
                summary: PetSummary(
                  id: 1,
                  name: 'Luna',
                  species: PetSpecies.cat,
                ),
                ordinal: 2,
                groupSize: 3,
              ),
            ),
          ),
          if (history != null)
            vaccinationHistoryProvider(1).overrideWith((ref) => history()),
        ],
        child: MaterialApp(
          navigatorKey: navigator,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const Scaffold(body: Text('Origen')),
        ),
      ),
    );
    unawaited(
      navigator.currentState!
          .push<int>(
            MaterialPageRoute(
              builder: (_) => VaccinationDetailScreen(
                petId: 1,
                vaccinationId: id,
                onEdit: edited.add,
              ),
            ),
          )
          .then(returned.add),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(
    WidgetTester tester,
    String label, {
    bool settle = true,
  }) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    if (settle) await tester.pumpAndSettle();
  }

  String date(WidgetTester tester, int month, int day) =>
      MaterialLocalizations.of(
        tester.element(find.byType(VaccinationDetailScreen)),
      ).formatCompactDate(DateTime.utc(2024, month, day));

  Future<VaccinationSnapshot> stored(WidgetTester tester) async =>
      (await tester.runAsync(() => repository.watchHistory(1).first))!;

  void testDetail(String name, WidgetTesterCallback body) {
    testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        // Dispose Drift stream listeners and let their deferred cleanup run.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      }
    });
  }

  testDetail('shows the saved notes and an unspecified forecast', (
    tester,
  ) async {
    await mount(tester, id: 3);
    expect(find.text('Triple, 1 de 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Luna, Gato, 2 de 3'), findsOneWidget);
    expect(find.text('Aplicada el ${date(tester, 2, 3)}'), findsOneWidget);
    expect(find.text('Observación guardada'), findsOneWidget);
    expect(find.text('Sin especificar'), findsOneWidget);
    expect(find.text('Completada'), findsNothing);
    expect(find.text('Editar'), findsOneWidget);
    expect(find.text(_delete), findsOneWidget);
  });

  testDetail('distinguishes actual and forecast dates and reacts to an edit', (
    tester,
  ) async {
    await mount(tester);
    expect(
      find.bySemanticsLabel(
        'Próxima dosis prevista para ${date(tester, 3, 1)}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Fecha real de aplicación ${date(tester, 3, 4)}'),
      findsOneWidget,
    );
    expect(find.text('Completada'), findsOneWidget);
    await tap(tester, 'Editar');
    expect(edited.single.notes, 'Nota anterior');
    await db.customStatement(
      "UPDATE vaccinations SET notes = 'Nota editada' WHERE id = 2",
    );
    db.notifyUpdates({TableUpdate.onTable(db.vaccinations)});
    await tester.pumpAndSettle();
    expect(find.text('Nota editada'), findsOneWidget);
    expect(find.text('Nota anterior'), findsNothing);
    await tap(tester, 'Editar');
    expect(edited.last.notes, 'Nota editada');
  });

  testDetail('external disappearance keeps the route open and blocks changes', (
    tester,
  ) async {
    await mount(tester, id: 3);
    await db.customStatement('DELETE FROM vaccinations WHERE id = 3');
    db.notifyUpdates({TableUpdate.onTable(db.vaccinations)});
    await tester.pumpAndSettle();
    expect(find.text(_missing), findsOneWidget);
    expect(find.text(_delete), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(returned, isEmpty);
    await tap(tester, _retry);
    expect(find.text(_missing), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(returned, [null]);
  });

  testDetail('retries a failed query and permits actions on readable entries', (
    tester,
  ) async {
    final snapshot = deriveVaccinationSnapshot(
      petId: 1,
      entries: (await stored(tester)).history,
      unreadableCount: 1,
    );
    var reads = 0;
    await mount(
      tester,
      history: () => ++reads == 1
          ? Stream.error(StateError('read failed'))
          : Stream.value(snapshot),
    );
    expect(find.text('No se pudo consultar el historial'), findsOneWidget);
    expect(find.text(_delete), findsNothing);
    expect(find.text('Editar'), findsNothing);
    await tap(tester, _retry);
    expect(reads, 2);
    expect(
      find.text('Historial incompleto: 1 entrada ilegible'),
      findsOneWidget,
    );
    expect(find.text('Editar'), findsOneWidget);
    expect(find.text(_delete), findsOneWidget);
  });

  testDetail(
    'confirmation announces both ordinals and explains both link effects',
    (tester) async {
      await mount(tester, scale: 2);
      final applied = date(tester, 2, 3);
      final restored = date(tester, 2, 1);
      final actual = date(tester, 3, 4);
      await tap(tester, _delete);
      final title =
          '¿Eliminar Triple, 2 de 2 del $applied de Luna, Gato, 2 de 3?';
      expect(find.text(title), findsOneWidget);
      expect(find.bySemanticsLabel(title), findsOneWidget);
      expect(
        find.text('La previsión del $restored volverá a Próximas dosis'),
        findsOneWidget,
      );
      expect(
        find.text('Se conservará la aplicación del $actual'),
        findsOneWidget,
      );
      for (final label in ['Cancelar', _confirm]) {
        final button = find.text(label);
        await tester.ensureVisible(button);
        final target = find.ancestor(
          of: button,
          matching: find.byType(
            label == 'Cancelar' ? TextButton : FilledButton,
          ),
        );
        expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      }
      await tap(tester, 'Cancelar');
      expect(find.text('Nota anterior'), findsOneWidget);
      await tap(tester, _delete);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(find.text('Nota anterior'), findsOneWidget);
      expect(returned, isEmpty);
      expect((await stored(tester)).completions, hasLength(2));
      expect(tester.takeException(), isNull);
    },
  );

  testDetail('double taps write once and back waits for confirmed deletion', (
    tester,
  ) async {
    await mount(tester);
    final initialOpens = opens;
    await tap(tester, _delete, settle: false);
    await tester.tap(find.text(_delete), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(opens, initialOpens + 1);
    pauseOpen = Completer<void>();
    await tap(tester, _confirm, settle: false);
    await tester.tap(find.text(_confirm), warnIfMissed: false);
    await tester.pump();
    expect(opens, initialOpens + 2);
    expect(find.text('Eliminando…'), findsOneWidget);
    final back = find.byWidgetPredicate(
      (w) => w is IconButton && w.tooltip == 'Volver',
    );
    expect(tester.widget<IconButton>(back).onPressed, isNull);
    await tester.tap(back, warnIfMissed: false);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(returned, isEmpty);

    pauseOpen!.complete();
    pauseOpen = null;
    await tester.pumpAndSettle();
    expect(returned, [2]);
    final snapshot = await stored(tester);
    expect(snapshot.history.map((entry) => entry.id), [4, 3, 1]);
    expect(snapshot.upcoming.single.id, 1);
    expect(snapshot.completions, isEmpty);
  });

  testDetail(
    'a failed deletion keeps detail and retry asks for fresh consent',
    (tester) async {
      await db.customStatement("""
      CREATE TRIGGER reject_delete BEFORE DELETE ON vaccinations
      BEGIN SELECT RAISE(ABORT, 'reject deletion'); END
      """);
      await mount(tester);
      await tap(tester, _delete);
      await tap(tester, _confirm);
      expect(find.text('No se eliminó la vacuna'), findsOneWidget);
      expect(find.text('Nota anterior'), findsOneWidget);
      expect(returned, isEmpty);
      expect((await stored(tester)).completions, hasLength(2));

      await db.customStatement('DROP TRIGGER reject_delete');
      await tap(tester, _retry);
      expect(find.text(_confirm), findsOneWidget);
      expect(returned, isEmpty);
      expect((await stored(tester)).history, hasLength(4));
      await tap(tester, _confirm);
      expect(returned, [2]);
      expect((await stored(tester)).history, hasLength(3));
    },
  );
}
