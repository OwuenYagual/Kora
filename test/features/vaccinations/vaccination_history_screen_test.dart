import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/vaccinations/domain/vaccination.dart';
import 'package:kora/features/vaccinations/domain/vaccination_rules.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_history_screen.dart';
import 'package:kora/features/vaccinations/presentation/vaccination_providers.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _petId = 7;
const _empty = 'Aún no hay vacunas registradas para esta mascota';
const _register = 'Registrar vacuna';
const _retry = 'Reintentar';
const _oldest = Vaccination(
  id: 1,
  petId: _petId,
  name: 'Rabia',
  appliedOn: '2025-01-05',
  nextDueOn: '2025-02-07',
);
const _firstDuplicate = Vaccination(
  id: 2,
  petId: _petId,
  name: 'Rabia',
  appliedOn: '2025-02-06',
);
const _lastDuplicate = Vaccination(
  id: 3,
  petId: _petId,
  name: 'Rabia',
  appliedOn: '2025-02-06',
);

void main() {
  late StreamController<VaccinationSnapshot> history;
  late int reads;
  late int registrations;
  late List<int> opened;

  setUp(() {
    history = StreamController.broadcast();
    addTearDown(history.close);
    reads = 0;
    registrations = 0;
    opened = [];
  });

  Future<void> mount(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vaccinationHistoryProvider(_petId).overrideWith((ref) {
            reads++;
            return history.stream;
          }),
          vaccinationIdentityProvider(_petId).overrideWithValue(
            AsyncData(
              PetListEntry(
                summary: PetSummary(
                  id: _petId,
                  name: 'Luna',
                  species: PetSpecies.cat,
                ),
                ordinal: 2,
                groupSize: 3,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: VaccinationHistoryScreen(
            petId: _petId,
            onRegister: () => registrations++,
            onOpenVaccination: opened.add,
          ),
        ),
      ),
    );
  }

  Future<void> emit(
    WidgetTester tester, {
    List<Vaccination> entries = const [],
    List<VaccinationCompletion> completions = const [],
    int unreadableCount = 0,
  }) async {
    history.add(
      deriveVaccinationSnapshot(
        petId: _petId,
        entries: entries,
        completions: completions,
        unreadableCount: unreadableCount,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows loading until a complete read confirms an empty history', (
    tester,
  ) async {
    await mount(tester);
    expect(find.text('Cargando…'), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(find.text(_register), findsNothing);

    await emit(tester);
    expect(find.text(_empty), findsOneWidget);
    expect(find.text('Cargando…'), findsNothing);
    await tester.tap(find.text(_register));
    expect(registrations, 1);
  });

  testWidgets('shows history order, completion and one announcement per entry', (
    tester,
  ) async {
    await mount(tester);
    await emit(
      tester,
      entries: [_firstDuplicate, _oldest, _lastDuplicate],
      completions: const [
        VaccinationCompletion(petId: _petId, sourceId: 1, actualId: 3),
      ],
    );

    final messages = AppLocalizations.of(
      tester.element(find.byType(VaccinationHistoryScreen)),
    );
    final species = messages.petSpeciesOrdinal(messages.petSpeciesCat, 2, 3);
    expect(find.text(species), findsOneWidget);
    expect(
      find.bySemanticsLabel(messages.petRowLabel('Luna', species)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Luna'), findsNothing);
    expect(find.bySemanticsLabel(species), findsNothing);

    final dates = MaterialLocalizations.of(
      tester.element(find.byType(VaccinationHistoryScreen)),
    );
    final applied =
        'Aplicada el ${dates.formatCompactDate(DateTime.utc(2025, 2, 6))}';
    final earlier =
        'Aplicada el ${dates.formatCompactDate(DateTime.utc(2025, 1, 5))}';
    final due =
        'Próxima dosis prevista para ${dates.formatCompactDate(DateTime.utc(2025, 2, 7))}';
    final first = find.text('Rabia, 1 de 2');
    final second = find.text('Rabia, 2 de 2');
    expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(second).dy));
    expect(
      tester.getTopLeft(second).dy,
      lessThan(tester.getTopLeft(find.text('Rabia')).dy),
    );
    expect(find.text('Completada'), findsOneWidget);
    expect(find.text(due), findsOneWidget);
    expect(find.bySemanticsLabel('Rabia, 1 de 2. $applied'), findsOneWidget);
    expect(find.bySemanticsLabel('Rabia, 2 de 2. $applied'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Rabia. $earlier. $due. Completada'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(applied), findsNothing);
    expect(find.bySemanticsLabel(due), findsNothing);
    expect(find.text(_empty), findsNothing);

    await tester.tap(first);
    await tester.tap(second);
    await tester.tap(find.text(_register));
    expect(opened, [3, 2]);
    expect(registrations, 1);
  });

  testWidgets('partial history warns about limited matches and keeps actions', (
    tester,
  ) async {
    await mount(tester);
    await emit(tester, entries: [_oldest], unreadableCount: 1);
    expect(
      find.text('Historial incompleto: 1 entrada ilegible'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Solo se comprobarán las coincidencias de las entradas disponibles',
      ),
      findsOneWidget,
    );
    expect(find.text(_retry), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    await tester.tap(find.text('Rabia'));
    await tester.tap(find.text(_register));
    expect(opened, [1]);
    expect(registrations, 1);
  });

  testWidgets('blocks changes when every row is unreadable', (tester) async {
    await mount(tester);
    await emit(tester, unreadableCount: 2);
    expect(
      find.text('Historial incompleto: 2 entradas ilegibles'),
      findsOneWidget,
    );
    expect(find.text(_retry), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(find.text(_register), findsNothing);
  });

  testWidgets('query failure blocks actions and retry starts a new read', (
    tester,
  ) async {
    await mount(tester);
    await emit(tester, entries: [_oldest]);
    history.addError(StateError('read failed'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo consultar el historial'), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(find.text(_register), findsNothing);
    expect(find.text('Rabia'), findsNothing);

    await tester.tap(find.text(_retry));
    await tester.pump();
    expect(reads, 2);
    expect(find.text('Cargando…'), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    await emit(tester, entries: [_oldest]);
    expect(find.text(_retry), findsNothing);
    expect(find.text('Rabia'), findsOneWidget);
  });

  testWidgets('maximum text can scroll to every action with 48 dp targets', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final name = List.filled(10, 'Vacuna X').join();
    await mount(tester, textScale: 2);
    await emit(
      tester,
      entries: [
        Vaccination(
          id: 4,
          petId: _petId,
          name: name,
          appliedOn: '2025-02-06',
          nextDueOn: '2026-02-06',
        ),
      ],
      unreadableCount: 1,
    );
    for (final label in [_retry, _register, name]) {
      final text = find.text(label);
      await tester.scrollUntilVisible(text, 100);
      await tester.pumpAndSettle();
      final announcement = label == name
          ? find.bySemanticsLabel(RegExp('^$name\\. Aplicada'))
          : find.bySemanticsLabel(label);
      expect(announcement, findsOneWidget);
      final target = find.ancestor(
        of: text,
        matching: find.byType(label == name ? InkWell : FilledButton),
      );
      final size = tester.getSize(target);
      expect(size.width, greaterThanOrEqualTo(48), reason: label);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
    await tester.tap(find.text(name));
    expect(opened, [4]);
    expect(tester.takeException(), isNull);
  });
}
