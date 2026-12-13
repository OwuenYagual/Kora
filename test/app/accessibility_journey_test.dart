import 'dart:async';
import 'dart:io';
import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/shared/theme/design_tokens.dart';
import 'package:kora/shared/widgets/section_layout.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('vaccinations survive SQLite failures and a fresh app session', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('kora-vaccinations-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/vaccinations.sqlite');
    const empty = 'Aún no hay vacunas registradas para esta mascota';
    const noneDue = 'No hay próximas dosis sin completar';
    const partial = 'Historial incompleto: 1 entrada ilegible';
    const homeHistory = 'Vacunas de Luna, Gato, 2 de 2';
    const pet = 'Luna, Gato, 2 de 2';
    late MaterialLocalizations dates;
    String date(int month, int day) =>
        dates.formatCompactDate(DateTime.utc(2024, month, day));
    String due() => 'Próxima dosis prevista para ${date(2, 1)}';
    String actual() => 'Fecha real de aplicación ${date(2, 4)}';
    Finder original() => find.bySemanticsLabel(
      'Triple. Aplicada el ${date(1, 2)}. ${due()}. Completada',
    );

    Future<void> tap(Finder target) async {
      await _tap(tester, target);
      await tester.pumpAndSettle();
    }

    Future<void> press(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    Finder field(String name) => find.byKey(ValueKey('vaccination-$name'));

    Future<void> enter(String name, String value) async {
      await tester.ensureVisible(field(name));
      await tester.enterText(field(name), value);
      await tester.pump();
    }

    String input(String name) =>
        tester.widget<TextFormField>(field(name)).controller!.text;

    Future<void> openForm(String name, String applied) async {
      await press('Registrar vacuna');
      expect(_tab('Inicio'), findsNothing);
      await enter('name', name);
      await enter('applied', applied);
    }

    Future<void> selectPrevision() async {
      expect(find.text('¿Corresponde a una dosis prevista?'), findsOneWidget);
      final option = find.byType(RadioListTile<int>);
      await tap(option);
      expect(
        tester.getSemantics(option).getSemanticsData().label,
        contains('prevista para ${date(2, 1)}'),
      );
      await press('Marcar como completada');
    }

    for (final reopening in [false, true]) {
      final database = AppDatabase(NativeDatabase(file));
      Future<AppDatabase> open() async => database;
      try {
        if (!reopening) {
          await database.customStatement('''
            INSERT INTO pets (id, name, species, birth_date) VALUES
              (1, 'Luna', 'cat', NULL), (2, 'Luna', 'cat', '2024-01-01');
            INSERT INTO vaccinations (pet_id, name, applied_on)
              VALUES (1, 'Rabia', '2024-01-01');
          ''');
        }
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageAccessProvider.overrideWithValue(
                DriftStorageAccess(open, releaseDatabase: database.close),
              ),
              appearanceRepositoryProvider.overrideWithValue(
                DriftAppearanceRepository(open),
              ),
              petRepositoryProvider.overrideWithValue(
                DriftPetRepository(
                  open,
                  countGraphemes: (text) => text.characters.length,
                  localToday: DateTime.now,
                ),
              ),
              vaccinationRepositoryProvider.overrideWithValue(
                DriftVaccinationRepository(
                  open,
                  countGraphemes: (text) => text.characters.length,
                ),
              ),
            ],
            child: const KoraApp(),
          ),
        );
        await tester.pumpAndSettle();
        dates = MaterialLocalizations.of(tester.element(_tab('Inicio')));

        if (!reopening) {
          await tap(_tab('Ajustes'));
          await tap(_option('Oscuro'));
          await tester.pumpAndSettle();
          await tap(_tab('Inicio'));
          await tap(find.bySemanticsLabel(homeHistory));
          expect(find.bySemanticsLabel(pet), findsOneWidget);
          expect(find.text(empty), findsOneWidget);
          expect(find.text('Rabia'), findsNothing);
          expect(_tab('Inicio'), findsNothing);

          final longName = 'a' * 81;
          final longNotes = 'b' * 501;
          await openForm(longName, '2024-02-30');
          await enter('notes', longNotes);
          await press('Guardar');
          expect(find.text('Usa hasta 80 caracteres'), findsOneWidget);
          expect(find.text('Usa hasta 500 caracteres'), findsOneWidget);
          expect(find.text('Introduce una fecha válida'), findsOneWidget);
          expect(input('name'), longName);
          expect(input('notes'), longNotes);
          await enter('name', 'a' * 80);
          await enter('applied', '2024-01-01');
          await enter('notes', 'b' * 500);
          await press('Guardar');
          expect(find.text('a' * 80), findsOneWidget);

          await openForm('Triple', '2024-01-02');
          await enter('due', '2024-02-01');
          await enter('notes', 'Control inicial');
          await press('Guardar');
          await openForm(' TRIPLE ', '2024-01-02');
          await press('Guardar');
          await press('Revisar');
          expect(input('name'), ' TRIPLE ');
          await press('Guardar');
          await press('Guardar de todas formas');
          final duplicate = find.bySemanticsLabel(
            'TRIPLE, 1 de 2. Aplicada el ${date(1, 2)}',
          );
          expect(duplicate, findsOneWidget);
          expect(
            find.bySemanticsLabel(RegExp(r'^Triple, 2 de 2\.')),
            findsOneWidget,
          );
          await tap(duplicate);
          await press('Eliminar vacuna');
          expect(
            find.textContaining('TRIPLE, 1 de 2'),
            findsAtLeastNWidgets(1),
          );
          await press('Cancelar');
          await press('Eliminar vacuna');
          await press('Eliminar');
          expect(duplicate, findsNothing);

          await back();
          expect(_tab('Inicio'), findsOneWidget);
          await tap(find.bySemanticsLabel(pet));
          expect(find.text(due()), findsOneWidget);
          await press('Triple');
          await back();
          expect(find.text('Próximas dosis'), findsOneWidget);
          await press('Vacunas');
          await openForm('Triple', '2024-02-04');
          await database.customStatement('''
            CREATE TRIGGER reject_link BEFORE INSERT ON vaccination_completions
            BEGIN SELECT RAISE(ABORT, 'reject link'); END;
          ''');
          await press('Guardar');
          await selectPrevision();
          const failed = 'No se guardó la vacuna';
          expect(find.bySemanticsLabel(failed), findsOneWidget);
          expect(
            tester.getSemantics(find.bySemanticsLabel(failed)),
            isSemantics(label: failed, isLiveRegion: true),
          );
          expect(input('applied'), '2024-02-04');
          expect(
            await database.select(database.vaccinations).get(),
            hasLength(3),
          );
          expect(
            await database.select(database.vaccinationCompletions).get(),
            isEmpty,
          );
          await database.customStatement('DROP TRIGGER reject_link');
          await press('Reintentar');
          final completion = await database
              .select(database.vaccinationCompletions)
              .getSingle();
          expect(completion.petId, 2);
          expect(find.text('Completada'), findsOneWidget);

          await tap(original());
          expect(find.text(due()), findsOneWidget);
          expect(find.text(actual()), findsOneWidget);
          await press('Editar');
          expect(input('notes'), 'Control inicial');
          await enter('notes', 'Borrador');
          await back();
          await press('Descartar cambios');
          expect(find.text('Control inicial'), findsOneWidget);
          await press('Editar');
          await enter('notes', 'Control confirmado');
          await press('Guardar');
          expect(find.text('Control confirmado'), findsOneWidget);
          await back();
          await back();
          expect(find.text(noneDue), findsOneWidget);
          await back();

          await database.customInsert(
            '''
            INSERT INTO vaccinations (pet_id, name, applied_on)
              VALUES (2, 'Ilegible', '2024-02-30');
          ''',
            updates: {database.vaccinations},
          );
          await tap(find.bySemanticsLabel(homeHistory));
          expect(find.bySemanticsLabel(partial), findsOneWidget);
          expect(find.text('Registrar vacuna'), findsOneWidget);
          expect(
            find.text(
              'Solo se comprobarán las coincidencias de las entradas disponibles',
            ),
            findsOneWidget,
          );
          expect(find.text(empty), findsNothing);
          expect(find.text('Ilegible'), findsNothing);
          await press('Registrar vacuna');
          expect(field('name'), findsOneWidget);
          await back();
          await database.customStatement(
            'ALTER TABLE vaccination_completions RENAME TO unavailable_completions',
          );
          await press('Reintentar');
          expect(
            find.text('No se pudo consultar el historial'),
            findsOneWidget,
          );
          expect(find.text('Registrar vacuna'), findsNothing);
          expect(find.text(empty), findsNothing);
          await database.customStatement(
            'ALTER TABLE unavailable_completions RENAME TO vaccination_completions',
          );
          await press('Reintentar');
          expect(find.text(partial), findsOneWidget);
          expect(find.text('Completada'), findsOneWidget);
        } else {
          expect(
            Theme.of(tester.element(_tab('Inicio'))).brightness,
            Brightness.dark,
          );
          await tap(find.bySemanticsLabel('Vacunas de Luna, Gato, 1 de 2'));
          expect(find.text('Rabia'), findsOneWidget);
          expect(find.text('Triple'), findsNothing);
          await back();
          await tap(find.bySemanticsLabel(homeHistory));
          expect(find.text('Rabia'), findsNothing);
          expect(find.text('Triple'), findsNWidgets(2));
          expect(find.text(partial), findsOneWidget);
          expect(find.text('Completada'), findsOneWidget);
          await tap(original());
          expect(find.text('Control confirmado'), findsOneWidget);
          expect(find.text(due()), findsOneWidget);
          expect(find.text(actual()), findsOneWidget);
          final stored = await database.select(database.vaccinations).get();
          expect(stored, hasLength(5));
          expect(
            stored.where((dose) => dose.appliedOn == '2024-02-30').single.name,
            'Ilegible',
          );
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await database.close();
      }
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('the Spanish journey is accessible with large $brightness text', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final roboto = FontLoader(DesignTokens.fontFamily)
          ..addFont(rootBundle.load('assets/fonts/roboto/Roboto-Variable.ttf'));
        await roboto.load();
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(240, 400);
      tester.view.padding = const FakeViewPadding(
        top: 16,
        bottom: 20,
        left: 8,
        right: 8,
      );
      addTearDown(tester.view.reset);
      final platform = tester.platformDispatcher;
      platform.localesTestValue = const [Locale('en', 'US')];
      platform.textScaleFactorTestValue = 3;
      platform.platformBrightnessTestValue = brightness;
      addTearDown(platform.clearLocalesTestValue);
      addTearDown(platform.clearTextScaleFactorTestValue);
      addTearDown(platform.clearPlatformBrightnessTestValue);

      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final probeTable = database.storageProbe;
      final probe = await database.select(probeTable).getSingle();
      await database.delete(probeTable).go();
      await database.customStatement(
        'ALTER TABLE pets RENAME TO unavailable_pets',
      );
      await database
          .into(database.appearancePreference)
          .insert(
            AppearancePreferenceCompanion.insert(
              mode: 'unknown',
              updatedAtUtcMs: 123,
            ),
          );
      final opens = <Completer<void>>[];
      final homeQuery = Completer<void>();
      Completer<void>? pendingSave;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageAccessProvider.overrideWithValue(
              DriftStorageAccess(() async {
                final open = Completer<void>();
                opens.add(open);
                await open.future;
                return database;
              }, releaseDatabase: () async {}),
            ),
            petRepositoryProvider.overrideWithValue(
              DriftPetRepository(
                () async {
                  await homeQuery.future;
                  return database;
                },
                countGraphemes: (text) => text.characters.length,
                localToday: DateTime.now,
              ),
            ),
            vaccinationRepositoryProvider.overrideWithValue(
              DriftVaccinationRepository(
                () async => database,
                countGraphemes: (text) => text.characters.length,
              ),
            ),
            appearanceRepositoryProvider.overrideWithValue(
              DriftAppearanceRepository(() async {
                await pendingSave?.future;
                return database;
              }),
            ),
          ],
          child: const KoraApp(),
        ),
      );

      const opening = 'Abriendo los datos del dispositivo';
      await _expectMessage(tester, opening, brightness);
      expect(_tab('Inicio'), findsNothing);
      expect(_tab('Ajustes'), findsNothing);
      opens.single.complete();
      await tester.pumpAndSettle();
      await _expectMessage(
        tester,
        'No se pudo acceder a los datos de este dispositivo',
        brightness,
      );

      await database.into(probeTable).insert(probe);
      await database.customStatement('PRAGMA query_only = ON');
      await _tapButton(tester, 'Reintentar');
      await _expectMessage(tester, opening, brightness);
      opens.last.complete();
      await tester.pumpAndSettle();
      await _expectMessage(
        tester,
        'No se pueden guardar cambios en este dispositivo',
        brightness,
      );

      await database.customStatement('PRAGMA query_only = OFF');
      await _tapButton(tester, 'Reintentar');
      await tester.pump(const Duration(seconds: 10));
      await _expectMessage(
        tester,
        'No se pudo confirmar el acceso a los datos a tiempo',
        brightness,
      );
      expect(_tab('Ajustes'), findsNothing);
      final expiredOpen = opens.last;
      await _tapButton(tester, 'Reintentar');
      expiredOpen.complete();
      await tester.pump();
      opens.last.complete();
      await tester.pump();

      await _expectMessage(tester, 'Consultando las mascotas', brightness);
      _expectTabs(tester, 'Inicio');
      const empty = 'Aún no tienes mascotas registradas';
      expect(find.text(empty), findsNothing);
      homeQuery.complete();
      await tester.pumpAndSettle();
      await _expectMessage(
        tester,
        'No se pudo consultar la lista de mascotas',
        brightness,
      );
      expect(find.text(empty), findsNothing);

      await _tap(tester, _tab('Ajustes'));
      _expectTabs(tester, 'Ajustes');
      await _tap(tester, _tab('Inicio'));
      await database.customStatement(
        'ALTER TABLE unavailable_pets RENAME TO pets',
      );
      await _tapButton(tester, 'Reintentar');
      await tester.pumpAndSettle();
      await _expectMessage(tester, empty, brightness);
      try {
        await _tapButton(tester, 'Registrar mascota');
        await tester.pumpAndSettle();
        expect(_tab('Inicio'), findsNothing);
        final name = find.byType(EditableText).first;
        await tester.ensureVisible(name);
        await tester.tap(name);
        await tester.pumpAndSettle();
        final nameFocus = tester.widget<EditableText>(name).focusNode;
        expect(nameFocus.hasFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(nameFocus.hasFocus, isFalse);
        expect(
          find.ancestor(
            of: find.byElementPredicate(
              (element) =>
                  element == FocusManager.instance.primaryFocus?.context,
            ),
            matching: find.byKey(const ValueKey('pet-species')),
          ),
          findsOneWidget,
        );
        await _tapButton(tester, 'Guardar');
        await tester.pumpAndSettle();
        expect(find.text('Completa este campo'), findsNWidgets(2));
        expect(
          find.bySemanticsLabel(RegExp('Completa este campo')),
          findsAtLeastNWidgets(2),
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      } catch (_) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        rethrow;
      }
      _expectTabs(tester, 'Inicio');
      await _tap(tester, _tab('Ajustes'));
      _expectTabs(tester, 'Ajustes');
      const warning =
          'No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo';
      await _expectMessage(tester, warning, brightness);
      await _expectOptions(tester, 'Sistema');

      final choosing = brightness == Brightness.light ? 'Oscuro' : 'Claro';
      final appliedBrightness = brightness == Brightness.light
          ? Brightness.dark
          : Brightness.light;
      await database.customStatement('PRAGMA query_only = ON');
      pendingSave = Completer<void>();
      await _tap(tester, _option(choosing));
      await _expectMessage(tester, 'Guardando la apariencia', brightness);
      pendingSave.complete();
      await tester.pumpAndSettle();
      await _expectMessage(
        tester,
        'No se guardó el cambio de apariencia',
        brightness,
      );
      await database.customStatement('PRAGMA query_only = OFF');
      await _tapButton(
        tester,
        'Reintentar',
        semanticsLabel: 'Reintentar guardar la apariencia',
      );
      _expectTabs(tester, 'Ajustes');
      await _expectOptions(tester, choosing);
      expect(
        Theme.of(tester.element(find.byType(SectionLayout))).brightness,
        appliedBrightness,
      );
      expect(find.text(warning), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  }
}

Future<void> _expectMessage(
  WidgetTester tester,
  String message,
  Brightness brightness,
) async {
  final text = find.text(message);
  await tester.ensureVisible(text);
  await tester.pump();
  _expectFullText(tester, text, message);
  final viewport = find.ancestor(of: text, matching: find.byType(Scrollable));
  final position = tester.state<ScrollableState>(viewport).position;
  final messageBounds = tester.getRect(text).translate(0, position.pixels);
  final viewportBounds = tester.getRect(viewport);
  expect(
    messageBounds.top - position.minScrollExtent,
    greaterThanOrEqualTo(viewportBounds.top),
  );
  expect(
    messageBounds.bottom - position.maxScrollExtent,
    lessThanOrEqualTo(viewportBounds.bottom + 0.5),
  );
  expect(Theme.of(tester.element(text)).brightness, brightness);
  final semantics = find.bySemanticsLabel(message);
  expect(semantics, findsOneWidget);
  expect(
    tester.getSemantics(semantics),
    isSemantics(label: message, isLiveRegion: true),
  );
}

void _expectFullText(WidgetTester tester, Finder text, String label) {
  final richText = find.descendant(of: text, matching: find.byType(RichText));
  final paragraph = tester.renderObject<RenderParagraph>(richText);
  expect(paragraph.text.toPlainText(), label);
  expect(paragraph.didExceedMaxLines, isFalse, reason: label);
  expect(paragraph.textScaler.scale(16), 48, reason: label);
  for (final word in RegExp(r'\S+').allMatches(label)) {
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: word.start, extentOffset: word.end),
    );
    expect(boxes, isNotEmpty, reason: label);
    for (final box in boxes) {
      expect(box.left, greaterThanOrEqualTo(-0.5), reason: label);
      expect(
        box.right,
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: label,
      );
      expect(
        box.bottom,
        lessThanOrEqualTo(paragraph.size.height + 0.5),
        reason: label,
      );
    }
  }
}

Finder _tab(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.role == SemanticsRole.tab &&
      widget.properties.label == label,
);

Finder _option(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.inMutuallyExclusiveGroup == true,
  ),
);

void _expectTabs(WidgetTester tester, String selected) {
  for (final label in ['Inicio', 'Ajustes']) {
    final tab = _tab(label);
    _expectTarget(tester, tab);
    _expectFullText(
      tester,
      find.descendant(of: tab, matching: find.text(label)),
      label,
    );
    expect(
      tester.getSemantics(tab),
      isSemantics(
        label: label,
        isSelected: label == selected,
        hasTapAction: true,
      ),
    );
  }
  expect(
    find.byIcon(selected == 'Inicio' ? Icons.home : Icons.settings),
    findsOneWidget,
  );
}

Future<void> _expectOptions(WidgetTester tester, String selected) async {
  for (final label in ['Sistema', 'Claro', 'Oscuro']) {
    final option = _option(label);
    await tester.ensureVisible(option);
    await tester.pump();
    _expectTarget(tester, option);
    _expectFullText(tester, find.text(label), label);
    expect(
      tester.getSemantics(option),
      isSemantics(
        label: label,
        hasCheckedState: true,
        isChecked: label == selected,
        hasTapAction: true,
      ),
    );
    expect(
      find.descendant(of: option, matching: find.byIcon(Icons.check)),
      label == selected ? findsOneWidget : findsNothing,
    );
  }
}

Future<void> _tapButton(
  WidgetTester tester,
  String label, {
  String? semanticsLabel,
}) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pump();
  _expectFullText(tester, find.text(label), label);
  final accessibleName = semanticsLabel ?? label;
  expect(
    tester.getSemantics(find.bySemanticsLabel(accessibleName)),
    isSemantics(label: accessibleName, isButton: true, hasTapAction: true),
  );
  await _tap(tester, button);
}

void _expectTarget(WidgetTester tester, Finder target) {
  expect(target.hitTestable(), findsOneWidget);
  expect(
    tester.getSize(target).shortestSide,
    greaterThanOrEqualTo(DesignTokens.minimumTapTarget),
  );
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  _expectTarget(tester, target);
  await tester.tap(target);
  await tester.pump();
}
