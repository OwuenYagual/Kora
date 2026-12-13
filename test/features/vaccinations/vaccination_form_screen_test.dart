import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_form_screen.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_providers.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _name = 'vaccination-name';
const _applied = 'vaccination-applied';
const _due = 'vaccination-due';
const _notes = 'vaccination-notes';

const _original = Vaccination(
  id: 1,
  petId: 1,
  name: 'Triple',
  appliedOn: '2024-02-01',
  nextDueOn: '2024-04-10',
  notes: 'Nota guardada',
);

void main() {
  late AppDatabase db;
  late DriftVaccinationRepository repository;
  late GlobalKey<NavigatorState> navigator;
  late Completer<void>? pauseWrite;
  late List<int?> returned;
  late int repositoryOpens;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    navigator = GlobalKey<NavigatorState>();
    pauseWrite = null;
    returned = [];
    repositoryOpens = 0;
    repository = DriftVaccinationRepository(
      () async {
        repositoryOpens++;
        await pauseWrite?.future;
        return db;
      },
      countGraphemes: (value) => value.characters.length,
      localToday: () => DateTime(2024, 5, 1),
    );
    await db.customStatement("""
      INSERT INTO pets (id, name, species, birth_date)
      VALUES (1, 'Luna', 'cat', '2024-01-01')
      """);
  });

  Future<void> seed({bool linked = false, bool multiple = false}) async {
    await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on, notes)
      VALUES (1, 1, 'Triple', '2024-02-01', '2024-04-10', 'Nota guardada'),
             (2, 1, 'Triple', '2024-04-01', NULL, NULL)
      """);
    if (linked) {
      await db.customStatement(
        'INSERT INTO vaccination_completions VALUES (1, 1, 2)',
      );
    }
    if (multiple) {
      await db.customStatement("""
        INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
        VALUES (3, 1, 'Triple', '2024-02-01', '2024-04-12')
        """);
    }
  }

  Future<void> mount(
    WidgetTester tester, {
    Vaccination? original,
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
                groupSize: 2,
              ),
            ),
          ),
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
              builder: (_) =>
                  VaccinationFormScreen(petId: 1, original: original),
            ),
          )
          .then(returned.add),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String key) => find.byKey(ValueKey(key));

  String input(WidgetTester tester, String key) =>
      tester.widget<TextFormField>(field(key)).controller!.text;

  Future<void> enter(WidgetTester tester, String key, String value) async {
    await tester.ensureVisible(field(key));
    await tester.enterText(field(key), value);
    await tester.pump();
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

  Future<void> fill(WidgetTester tester, {String name = 'Triple'}) async {
    await enter(tester, _name, name);
    await enter(tester, _applied, '2024-04-01');
  }

  Future<VaccinationSnapshot> storedHistory(WidgetTester tester) async =>
      (await tester.runAsync(() => repository.watchHistory(1).first))!;

  testWidgets(
    'requires name and civil date and keeps overlong input for correction',
    (tester) async {
      await mount(tester);
      expect(find.bySemanticsLabel('Luna, Gato, 2 de 2'), findsOneWidget);
      expect(
        find.text('Nombre de la vacuna (campo obligatorio)'),
        findsOneWidget,
      );
      expect(
        find.text('Fecha de aplicación (AAAA-MM-DD) (campo obligatorio)'),
        findsOneWidget,
      );
      await tap(tester, 'Guardar');
      expect(find.text('Completa este campo'), findsNWidgets(2));
      expect(returned, isEmpty);

      final name = 'a' * 81;
      final notes = 'b' * 501;
      await enter(tester, _name, name);
      await enter(tester, _applied, '2024-02-30');
      await enter(tester, _notes, notes);
      await tap(tester, 'Guardar');
      expect(find.text('Usa hasta 80 caracteres'), findsOneWidget);
      expect(find.text('Introduce una fecha válida'), findsOneWidget);
      expect(find.text('Usa hasta 500 caracteres'), findsOneWidget);
      expect(input(tester, _name), name);
      expect(input(tester, _notes), notes);

      await fill(tester, name: '  Rabia  ');
      await enter(tester, _applied, '2023-12-31');
      await tap(tester, 'Guardar');
      expect(
        find.text('La aplicación no puede ser anterior al nacimiento'),
        findsOneWidget,
      );
      await enter(tester, _applied, '2024-05-02');
      await tap(tester, 'Guardar');
      expect(
        find.text('La fecha no puede ser posterior a hoy'),
        findsOneWidget,
      );
      await enter(tester, _applied, '2024-04-01');
      await enter(tester, _due, '2024-04-01');
      await enter(tester, _notes, '  Consulta  ');
      await tap(tester, 'Guardar');
      expect(
        find.text('La próxima dosis debe ser posterior a la aplicación'),
        findsOneWidget,
      );
      await enter(tester, _due, '2024-04-02');
      await tap(tester, 'Guardar');
      expect(returned, hasLength(1));
      final saved = (await storedHistory(tester)).history.single;
      expect(saved.name, 'Rabia');
      expect(saved.appliedOn, '2024-04-01');
      expect(saved.nextDueOn, '2024-04-02');
      expect(saved.notes, 'Consulta');
    },
  );

  testWidgets('edit prefills saved fields and clears both optional values', (
    tester,
  ) async {
    await seed();
    await mount(tester, original: _original);
    expect(input(tester, _name), 'Triple');
    expect(input(tester, _applied), '2024-02-01');
    expect(input(tester, _due), '2024-04-10');
    expect(input(tester, _notes), 'Nota guardada');
    await enter(tester, _due, '');
    await enter(tester, _notes, '  ');
    await tap(tester, 'Guardar');
    expect(returned, [1]);
    final snapshot = await storedHistory(tester);
    expect(snapshot.history, hasLength(2));
    final saved = snapshot.history.singleWhere((entry) => entry.id == 1);
    expect(saved.nextDueOn, isNull);
    expect(saved.notes, isNull);
  });

  for (final choose in [true, false]) {
    testWidgets(
      'reviews duplicates and ${choose ? 'chooses' : 'skips'} a forecast',
      (tester) async {
        await seed(multiple: true);
        await mount(tester);
        await fill(tester);
        await tap(tester, 'Guardar');
        expect(
          find.text('Ya hay una vacuna con ese nombre y fecha'),
          findsOneWidget,
        );
        await tap(tester, 'Revisar');
        expect(input(tester, _name), 'Triple');
        final appliedInput = find.descendant(
          of: field(_applied),
          matching: find.byType(EditableText),
        );
        expect(
          tester.widget<EditableText>(appliedInput).focusNode.hasFocus,
          isTrue,
        );
        await tap(tester, 'Guardar');
        await tap(tester, 'Guardar de todas formas');
        expect(find.text('¿Corresponde a una dosis prevista?'), findsOneWidget);
        expect(find.textContaining('prevista para'), findsNWidgets(2));
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(input(tester, _applied), '2024-04-01');
        await tap(tester, 'Guardar');
        await tap(tester, 'Guardar de todas formas');
        if (choose) {
          final candidates = find.textContaining('prevista para');
          final selection = candidates.last;
          await tester.ensureVisible(selection);
          await tester.tap(selection);
          await tester.pumpAndSettle();
          await tap(tester, 'Marcar como completada');
        } else {
          await tap(tester, 'Continuar sin vincular');
        }
        expect(returned, hasLength(1));
        final snapshot = await storedHistory(tester);
        expect(snapshot.history, hasLength(4));
        expect(
          snapshot.completions.map((link) => link.sourceId),
          choose ? [1] : isEmpty,
        );
      },
    );
  }

  testWidgets('explains unlinking and preserves the draft until confirmed', (
    tester,
  ) async {
    await seed(linked: true);
    await mount(tester, original: _original);
    await enter(tester, _name, 'Rabia');
    await tap(tester, 'Guardar');
    expect(find.text('Se desvincularán estas aplicaciones'), findsOneWidget);
    expect(find.textContaining('volverá a Próximas dosis'), findsOneWidget);
    await tap(tester, 'Cancelar');
    expect(input(tester, _name), 'Rabia');
    expect((await storedHistory(tester)).completions, hasLength(1));
    await tap(tester, 'Guardar');
    await tap(tester, 'Confirmar cambios');
    expect(returned, [1]);
    final snapshot = await storedHistory(tester);
    expect(snapshot.history, hasLength(2));
    expect(snapshot.completions, isEmpty);
    expect(snapshot.upcoming.single.id, 1);
  });

  testWidgets(
    'back gesture and button distinguish keeping and discarding changes',
    (tester) async {
      await mount(tester);
      await fill(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.text('¿Descartar los cambios de esta vacuna?'),
        findsOneWidget,
      );
      await tap(tester, 'Seguir editando');
      expect(input(tester, _name), 'Triple');
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      await tap(tester, 'Descartar cambios');
      expect(returned, [null]);
      expect((await storedHistory(tester)).history, isEmpty);

      await mount(tester);
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(returned, [null, null]);
    },
  );

  testWidgets(
    'blocks back and repeated save during a write, then retries a failure',
    (tester) async {
      await db.customStatement("""
      CREATE TRIGGER reject_write BEFORE INSERT ON vaccinations
      BEGIN SELECT RAISE(ABORT, 'reject write'); END
      """);
      await mount(tester);
      await fill(tester);
      pauseWrite = Completer<void>();
      await tap(tester, 'Guardar', settle: false);
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      expect(repositoryOpens, 1);
      expect(find.text('Guardando…'), findsOneWidget);
      final backButton = find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Volver',
      );
      expect(tester.widget<IconButton>(backButton).onPressed, isNull);
      await tester.tap(find.byTooltip('Volver'), warnIfMissed: false);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(returned, isEmpty);

      pauseWrite!.complete();
      pauseWrite = null;
      await tester.pumpAndSettle();
      expect(find.text('No se guardó la vacuna'), findsOneWidget);
      expect(input(tester, _name), 'Triple');
      expect(input(tester, _applied), '2024-04-01');
      await db.customStatement('DROP TRIGGER reject_write');
      await tap(tester, 'Reintentar');
      expect(returned, hasLength(1));
      expect((await storedHistory(tester)).history, hasLength(1));
    },
  );

  testWidgets('large text reaches the discard actions without overflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, scale: 2);
    await enter(tester, _name, 'Triple');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final discard = find.widgetWithText(FilledButton, 'Descartar cambios');
    await tester.ensureVisible(discard);
    expect(tester.getSize(discard).height, greaterThanOrEqualTo(48));
    await tap(tester, 'Descartar cambios');
    expect(returned, [null]);
    expect(tester.takeException(), isNull);
  });
}
