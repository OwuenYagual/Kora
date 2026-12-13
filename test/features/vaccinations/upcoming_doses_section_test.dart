import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart' show AppDatabase;
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_draft.dart';
import 'package:kora/features/vaccinations/domain/vaccination_repository.dart';
import 'package:kora/features/vaccinations/presentation/upcoming_doses_section.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _empty = 'No hay próximas dosis sin completar';
const _partial = 'Historial incompleto: 1 entrada ilegible';
const _retry = 'Reintentar';
const _today = '2024-03-01';

void main() {
  late AppDatabase db;
  late DriftVaccinationRepository repository;
  late Completer<void>? pauseRead;
  late bool failRead;
  late int reads;
  late List<int> opened;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    pauseRead = null;
    failRead = false;
    reads = 0;
    opened = [];
    repository = DriftVaccinationRepository(
      () async {
        reads++;
        await pauseRead?.future;
        if (failRead) throw StateError('storage unavailable');
        return db;
      },
      countGraphemes: (value) => value.characters.length,
      localToday: () => DateTime(2024, 3, 1),
    );
    await db.customStatement("""
      INSERT INTO pets (id, name, species)
      VALUES (1, 'Luna', 'cat'), (2, 'Nube', 'dog')
      """);
  });

  void testSection(String name, WidgetTesterCallback body) {
    testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        // Dispose the Drift subscription before closing its in-memory database.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      }
    });
  }

  Future<void> mount(
    WidgetTester tester, {
    double scale = 1,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vaccinationRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Ficha de Luna'),
                  UpcomingDosesSection(petId: 1, onOpenVaccination: opened.add),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  String date(WidgetTester tester, String isoDate) {
    final context = tester.element(find.byType(UpcomingDosesSection));
    return MaterialLocalizations.of(context)
        .formatCompactDate(DateTime.parse('${isoDate}T00:00:00Z'));
  }

  String forecast(WidgetTester tester, String isoDate) =>
      'Próxima dosis prevista para ${date(tester, isoDate)}';

  String announcement(
    WidgetTester tester,
    String title,
    String dueLabel,
    String appliedOn,
  ) => '$title. $dueLabel. Aplicada el ${date(tester, appliedOn)}';

  testSection(
    'orders past, current and future dates with history ties and ordinals',
    (tester) async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES (1, 1, 'Rabia', '2024-02-01', '2024-02-29'),
             (2, 1, 'Triple', '2024-02-15', '2024-03-01'),
             (3, 1, 'Triple', '2024-02-15', '2024-03-01'),
             (4, 1, 'Triple', '2024-02-15', NULL),
             (5, 1, 'Triple', '2024-02-14', '2024-03-01'),
             (6, 1, 'Leptospirosis', '2024-02-20', '2024-03-02'),
             (7, 2, 'Otra mascota', '2024-02-01', '2024-02-28'),
             (8, 1, 'Sin fecha', '2024-02-16', NULL)
      """);
      await mount(tester);
      expect(find.text('Próximas dosis'), findsOneWidget);
      expect(find.text('Triple, 1 de 3'), findsNothing);
      expect(find.text('Sin fecha'), findsNothing);
      expect(find.text('Otra mascota'), findsNothing);
      expect(find.text(_empty), findsNothing);
      final yesterday = forecast(tester, '2024-02-29');
      final today = forecast(tester, _today);
      final tomorrow = forecast(tester, '2024-03-02');
      expect(find.text(yesterday), findsOneWidget);
      expect(find.text(today), findsNWidgets(3));
      expect(find.text(tomorrow), findsOneWidget);
      expect(find.bySemanticsLabel(today), findsNothing);

      var priorY = 0.0;
      for (final (title, due, applied) in [
        ('Rabia', yesterday, '2024-02-01'),
        ('Triple, 2 de 3', today, '2024-02-15'),
        ('Triple, 3 de 3', today, '2024-02-15'),
        ('Triple', today, '2024-02-14'),
        ('Leptospirosis', tomorrow, '2024-02-20'),
      ]) {
        final action = find.bySemanticsLabel(
          announcement(tester, title, due, applied),
        );
        expect(action, findsOneWidget);
        final y = tester.getTopLeft(find.text(title)).dy;
        expect(y, greaterThan(priorY));
        priorY = y;
        await tester.tap(action);
      }
      expect(opened, [1, 3, 2, 5, 6]);
    },
  );

  testSection('waits for a complete read before showing an empty forecast', (
    tester,
  ) async {
    await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on)
      VALUES (1, 1, 'Rabia', '2024-01-15')
      """);
    pauseRead = Completer<void>();
    await mount(tester, settle: false);
    expect(find.text('Cargando…'), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    pauseRead!.complete();
    pauseRead = null;
    await tester.pumpAndSettle();
    expect(find.text(_empty), findsOneWidget);
    expect(find.text('Cargando…'), findsNothing);
    expect(find.text('Rabia'), findsNothing);
  });

  testSection(
    'updates the forecast after edit, completion and confirmed deletion',
    (tester) async {
      const original = Vaccination(
        id: 1,
        petId: 1,
        name: 'Rabia',
        appliedOn: '2024-02-01',
        nextDueOn: '2024-02-29',
      );
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES (1, 1, 'Rabia', '2024-02-01', '2024-02-29')
      """);
      await mount(tester);
      final oldDue = forecast(tester, '2024-02-29');
      final newDue = forecast(tester, '2024-03-02');
      expect(find.text(oldDue), findsOneWidget);
      expect(
        await repository.update(
          1,
          original,
          const VaccinationDraft(
            name: 'Rabia',
            appliedOn: '2024-02-01',
            nextDueOn: '2024-03-02',
          ),
        ),
        isA<VaccinationSaved>(),
      );
      await tester.pumpAndSettle();
      expect(find.text(oldDue), findsNothing);
      expect(find.text(newDue), findsOneWidget);

      const draft = VaccinationDraft(name: 'Rabia', appliedOn: _today);
      final question =
          await repository.create(1, draft) as VaccinationForecastQuestion;
      final saved = await repository.create(
        1,
        draft,
        question.choose(1),
      ) as VaccinationSaved;
      await tester.pumpAndSettle();
      expect(find.text(newDue), findsNothing);
      expect(find.text(_empty), findsOneWidget);

      final actual = Vaccination(
        id: saved.id,
        petId: 1,
        name: 'Rabia',
        appliedOn: _today,
      );
      final confirmation =
          await repository.delete(1, actual) as VaccinationDeleteQuestion;
      expect(
        await repository.delete(1, actual, confirmation.confirm()),
        isA<VaccinationDeleted>(),
      );
      await tester.pumpAndSettle();
      expect(find.text(_empty), findsNothing);
      await tester.tap(
        find.bySemanticsLabel(
          announcement(tester, 'Rabia', newDue, '2024-02-01'),
        ),
      );
      expect(opened, [1]);
    },
  );

  testSection(
    'keeps partial readings actionable and avoids a false empty after losing the only row',
    (tester) async {
      await db.customStatement("""
      INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on)
      VALUES (1, 1, 'Legible', '2024-02-01', '2024-03-01'),
             (2, 1, 'Ilegible', '2024-02-30', '2024-03-02')
      """);
      await mount(tester);
      expect(find.text(_partial), findsOneWidget);
      expect(find.text(_retry), findsOneWidget);
      expect(find.text('Ilegible'), findsNothing);
      await tester.tap(
        find.bySemanticsLabel(
          announcement(
            tester,
            'Legible',
            forecast(tester, _today),
            '2024-02-01',
          ),
        ),
      );
      expect(opened, [1]);

      await db.customUpdate(
        'UPDATE vaccinations SET next_due_on = NULL WHERE id = 1',
        updates: {db.vaccinations},
      );
      await tester.pumpAndSettle();
      expect(find.text('Legible'), findsNothing);
      expect(find.text(_partial), findsOneWidget);
      expect(find.text(_empty), findsNothing);

      await db.customUpdate(
        'DELETE FROM vaccinations WHERE id = 1',
        updates: {db.vaccinations},
      );
      await tester.pumpAndSettle();
      expect(find.text(_partial), findsOneWidget);
      expect(find.text(_empty), findsNothing);
      expect(find.text(_retry), findsOneWidget);
    },
  );

  testSection(
    'a full failure stays inside the section and can retry the real read',
    (tester) async {
      failRead = true;
      await mount(tester);
      expect(find.text('Ficha de Luna'), findsOneWidget);
      expect(find.text('No se pudo consultar el historial'), findsOneWidget);
      expect(find.text(_empty), findsNothing);
      expect(find.text(_retry), findsOneWidget);
      expect(reads, 1);

      failRead = false;
      await tester.tap(find.text(_retry));
      await tester.pumpAndSettle();
      expect(find.text(_empty), findsOneWidget);
      expect(find.text(_retry), findsNothing);
      expect(reads, 2);
    },
  );

  testSection('large text preserves the full row and a 48 dp target', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final name = List.filled(10, 'Vacuna X').join();
    await db.customStatement(
      'INSERT INTO vaccinations (id, pet_id, name, applied_on, next_due_on) VALUES (1, 1, ?, ?, ?)',
      [name, '2024-02-01', _today],
    );
    await mount(tester, scale: 2);
    final title = find.text(name);
    await tester.ensureVisible(title);
    final target = find.ancestor(of: title, matching: find.byType(InkWell));
    expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
    expect(
      find.bySemanticsLabel(
        announcement(tester, name, forecast(tester, _today), '2024-02-01'),
      ),
      findsOneWidget,
    );
    await tester.tap(title);
    expect(opened, [1]);
    expect(tester.takeException(), isNull);
  });
}
