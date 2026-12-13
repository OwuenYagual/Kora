import 'dart:convert';
import 'dart:io';
import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/presentation/settings_screen.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';
import 'package:kora/features/vaccinations/data/drift_vaccination_repository.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'profiles survive reopening and vaccine drafts survive resuming',
    (tester) async {
      final platform = tester.platformDispatcher;
      platform.localesTestValue = const [Locale('en', 'US')];
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearLocalesTestValue);
      addTearDown(platform.clearPlatformBrightnessTestValue);
      addTearDown(platform.clearTextScaleFactorTestValue);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      final directory = Directory.systemTemp.createTempSync('kora-pets-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/profiles.sqlite');
      const channel = MethodChannel('kora/pet_photo');
      final messenger = tester.binding.defaultBinaryMessenger;
      final jpeg = base64Decode(_jpeg);
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'pick');
        return {'photoJpeg': jpeg, 'thumbnailJpeg': jpeg};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      Future<void> tap(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      Future<void> checkProfiles() async {
        expect(find.text('Luna'), findsNWidgets(2));
        expect(find.byType(Image), findsOneWidget);
        for (final index in [1, 2]) {
          final label = 'Luna, Conejo, $index de 2';
          final row = find.bySemanticsLabel(label);
          await tester.ensureVisible(row);
          await tester.pump();
          expect(
            tester.getSemantics(row),
            isSemantics(label: label, isButton: true, hasTapAction: true),
          );
          await tester.tap(row);
          await tester.pumpAndSettle();
          expect(find.text('Luna'), findsOneWidget);
          expect(find.text('Conejo, $index de 2'), findsOneWidget);
          expect(
            find.text('No hay próximas dosis sin completar'),
            findsOneWidget,
          );
          expect(
            find.text('Belier'),
            index == 1 ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(Image),
            index == 1 ? findsOneWidget : findsNothing,
          );
          await back();
        }
      }

      for (final reopening in [false, true]) {
        final database = AppDatabase(NativeDatabase(file));
        Future<AppDatabase> open() async => database;
        try {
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
          if (!reopening) {
            expect(
              find.text('Aún no tienes mascotas registradas'),
              findsOneWidget,
            );
            await tap('Ajustes');
            await tap('Oscuro');
            await back();
            final fields = find.byType(EditableText);
            for (final withPhoto in [true, false]) {
              await tap('Registrar mascota');
              await tester.enterText(fields.first, 'Luna');
              await tester.pump();
              final species = find.text('Elige la especie');
              await tester.ensureVisible(species);
              await tester.tapAt(tester.getCenter(species));
              await tester.pumpAndSettle();
              await tap('Otra');
              await tap('Guardar');
              expect(find.text('Completa este campo'), findsOneWidget);
              await tester.enterText(fields.at(1), 'Conejo');
              if (withPhoto) {
                await tap('Añadir foto');
                await tap('Elegir del dispositivo');
                expect(find.byType(Image), findsOneWidget);
              }
              await tap('Guardar');
            }
            await tap('Conejo, 1 de 2');
            await tap('Editar mascota');
            await tap('Quitar foto');
            await back();
            await tap('Descartar cambios');
            expect(find.byType(Image), findsOneWidget);
            await tap('Editar mascota');
            await tester.enterText(fields.at(2), 'Belier');
            await database.customStatement('PRAGMA query_only = ON');
            await tap('Guardar');
            const failure = 'No se guardó la ficha';
            expect(
              tester.getSemantics(find.bySemanticsLabel(failure)),
              isSemantics(label: failure, isLiveRegion: true),
            );
            expect(find.text('Belier'), findsOneWidget);
            await database.customStatement('PRAGMA query_only = OFF');
            await tap('Reintentar');
            expect(find.text('Belier'), findsOneWidget);
            await back();
          }
          expect(
            Theme.of(tester.element(_tab('Inicio'))).brightness,
            Brightness.dark,
          );
          await checkProfiles();
          final saved = await database
              .customSelect(
                'SELECT photo_jpeg, thumbnail_jpeg FROM pets WHERE photo_jpeg IS NOT NULL',
              )
              .getSingle();
          expect(saved.data['photo_jpeg'], orderedEquals(jpeg));
          expect(saved.data['thumbnail_jpeg'], orderedEquals(jpeg));
          if (reopening) {
            platform.textScaleFactorTestValue = 2;
            tester.view.physicalSize = const Size(320, 568);
            for (final (label, brightness) in [
              ('Oscuro', Brightness.dark),
              ('Claro', Brightness.light),
            ]) {
              await tap('Ajustes');
              await tap(label);
              await back();
              final history = find.bySemanticsLabel(
                'Vacunas de Luna, Conejo, 2 de 2',
              );
              await tester.ensureVisible(history);
              await tester.pumpAndSettle();
              expect(
                tester.getSize(history).shortestSide,
                greaterThanOrEqualTo(48),
              );
              expect(
                tester.getSemantics(history),
                isSemantics(
                  label: 'Vacunas de Luna, Conejo, 2 de 2',
                  isButton: true,
                  hasTapAction: true,
                ),
              );
              await tester.tap(history);
              await tester.pumpAndSettle();
              await tap('Registrar vacuna');
              final name = find.byKey(const ValueKey('vaccination-name'));
              final applied = find.byKey(const ValueKey('vaccination-applied'));
              tester.view.viewInsets = const FakeViewPadding(bottom: 220);
              await tester.ensureVisible(name);
              await tester.enterText(name, 'Triple');
              await tester.pumpAndSettle();
              EditableText input(Finder field) => tester.widget<EditableText>(
                find.descendant(of: field, matching: find.byType(EditableText)),
              );
              final nameInput = input(name);
              final appliedInput = input(applied);
              expect(tester.testTextInput.isVisible, isTrue);
              expect(nameInput.focusNode.hasFocus, isTrue);
              expect(
                tester.getSize(name).shortestSide,
                greaterThanOrEqualTo(48),
              );
              expect(
                find.bySemanticsLabel(
                  RegExp(r'Nombre de la vacuna \(campo obligatorio\)'),
                ),
                findsAtLeastNWidgets(1),
              );
              await _resumeAfterBrightnessChange(
                tester,
                brightness == Brightness.light
                    ? Brightness.dark
                    : Brightness.light,
              );
              final context = tester.element(name);
              expect(nameInput.controller.text, 'Triple');
              expect(nameInput.focusNode.hasFocus, isTrue);
              expect(Theme.of(context).brightness, brightness);
              expect(Localizations.localeOf(context), const Locale('es'));
              expect(MediaQuery.textScalerOf(context).scale(16), 32);
              await tester.sendKeyEvent(LogicalKeyboardKey.tab);
              await tester.pumpAndSettle();
              expect(appliedInput.focusNode.hasFocus, isTrue);
              expect(
                find.bySemanticsLabel(
                  RegExp(r'Fecha de aplicación .*campo obligatorio'),
                ),
                findsAtLeastNWidgets(1),
              );
              final save = find.widgetWithText(FilledButton, 'Guardar');
              await tester.ensureVisible(save);
              await tester.pumpAndSettle();
              expect(save.hitTestable(), findsOneWidget);
              expect(
                tester.getSize(save).shortestSide,
                greaterThanOrEqualTo(48),
              );
              expect(
                tester.getSemantics(find.bySemanticsLabel('Guardar')),
                isSemantics(
                  label: 'Guardar',
                  isButton: true,
                  hasTapAction: true,
                ),
              );
              await tap('Guardar');
              expect(
                find.bySemanticsLabel(RegExp('Completa este campo')),
                findsAtLeastNWidgets(1),
              );
              tester.view.resetViewInsets();
              await back();
              await tap('Seguir editando');
              expect(nameInput.controller.text, 'Triple');
              await back();
              await tap('Descartar cambios');
              expect(
                find.text('Aún no hay vacunas registradas para esta mascota'),
                findsOneWidget,
              );
              await back();
              expect(_tab('Inicio'), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(Duration.zero);
          await database.close();
        }
      }
    },
  );

  testWidgets('An English device gets Spanish messages and control labels', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    platform.localesTestValue = const [Locale('en', 'US')];
    addTearDown(platform.clearLocalesTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupControllerProvider.overrideWith(
            () => _FixedStartup(StartupBlocked.checking),
          ),
        ],
        child: const KoraApp(),
      ),
    );
    final context = tester.element(
      find.text('Abriendo los datos del dispositivo'),
    );
    expect(Localizations.localeOf(context), const Locale('es'));
    expect(WidgetsLocalizations.of(context).copyButtonLabel, 'Copiar');

    final messages = AppLocalizations.of(context);
    expect(messages.startupLoading, 'Abriendo los datos del dispositivo');
    expect(
      messages.startupReadFailed,
      'No se pudo acceder a los datos de este dispositivo',
    );
    expect(
      messages.startupWriteFailed,
      'No se pueden guardar cambios en este dispositivo',
    );
    expect(
      messages.startupTimedOut,
      'No se pudo confirmar el acceso a los datos a tiempo',
    );
    expect(messages.home, 'Inicio');
    expect(messages.settings, 'Ajustes');
    expect(messages.openSettings, 'Abrir Ajustes');
    expect(messages.homeLoading, 'Consultando las mascotas');
    expect(messages.homeEmpty, 'Aún no tienes mascotas registradas');
    expect(
      messages.homeQueryFailed,
      'No se pudo consultar la lista de mascotas',
    );
    expect(messages.homeUnreadable(1), 'No se pudo abrir 1 ficha');
    expect(messages.homeUnreadable(2), 'No se pudieron abrir 2 fichas');
    expect(messages.appearance, 'Apariencia');
    expect(messages.themeSystem, 'Sistema');
    expect(messages.themeLight, 'Claro');
    expect(messages.themeDark, 'Oscuro');
    expect(messages.themeSaving, 'Guardando la apariencia');
    expect(
      messages.themeReadFailed,
      'No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo',
    );
    expect(messages.themeSaveFailed, 'No se guardó el cambio de apariencia');
    expect(messages.retry, 'Reintentar');
    expect(messages.retrySaveAppearance, 'Reintentar guardar la apariencia');
  });

  testWidgets('An English device gets the Spanish vaccination catalog', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    platform.localesTestValue = const [Locale('en', 'US')];
    addTearDown(platform.clearLocalesTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupControllerProvider.overrideWith(
            () => _FixedStartup(StartupBlocked.checking),
          ),
        ],
        child: const KoraApp(),
      ),
    );
    final context = tester.element(
      find.text('Abriendo los datos del dispositivo'),
    );
    final locale = Localizations.localeOf(context);
    expect(locale, const Locale('es'));
    final messages = AppLocalizations.of(context);

    expect(messages.vaccinationHistory, 'Vacunas');
    expect(messages.vaccinationRegister, 'Registrar vacuna');
    expect(
      messages.vaccinationPartial(1),
      'Historial incompleto: 1 entrada ilegible',
    );
    expect(
      messages.vaccinationPartial(3),
      'Historial incompleto: 3 entradas ilegibles',
    );
    expect(
      messages.petRequiredField(messages.vaccinationName),
      'Nombre de la vacuna (campo obligatorio)',
    );
    expect(
      messages.petRequiredField(messages.vaccinationAppliedInput),
      'Fecha de aplicación (AAAA-MM-DD) (campo obligatorio)',
    );
    expect(messages.petRequiredError, 'Completa este campo');

    final pet = messages.petRowLabel(
      'Luna',
      messages.petSpeciesOrdinal('Gato', 2, 3),
    );
    final name = messages.vaccinationOrdinal('Triple', 1, 2);
    expect(messages.vaccinationOpen(pet), 'Vacunas de Luna, Gato, 2 de 3');
    expect(name, 'Triple, 1 de 2');

    final dateFormat = DateFormat.yMMMMd(locale.toLanguageTag());
    final due = dateFormat.format(DateTime(2026, 12, 31));
    final actual = dateFormat.format(DateTime(2027, 1, 2));
    expect(
      messages.vaccinationDue(due),
      'Próxima dosis prevista para 31 de diciembre de 2026',
    );
    expect(
      messages.vaccinationActual(actual),
      'Fecha real de aplicación 2 de enero de 2027',
    );
    expect(
      messages.vaccinationDeleteTitle(name, actual, pet),
      '¿Eliminar Triple, 1 de 2 del 2 de enero de 2027 de Luna, Gato, 2 de 3?',
    );
    expect(messages.vaccinationSaveFailed, 'No se guardó la vacuna');
    expect(
      messages.vaccinationDiscard,
      '¿Descartar los cambios de esta vacuna?',
    );
  });

  for (final (choice, initialDeviceBrightness, expectedTheme, label) in [
    (AppearanceChoice.system, Brightness.light, KoraTheme.dark, 'Sistema'),
    (AppearanceChoice.light, Brightness.light, KoraTheme.light, 'Claro'),
    (AppearanceChoice.dark, Brightness.dark, KoraTheme.dark, 'Oscuro'),
  ]) {
    testWidgets('the first resumed frame keeps Settings with ${choice.name}', (
      tester,
    ) async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = DriftAppearanceRepository(() async => database);
      if (choice != AppearanceChoice.system) await repository.save(choice);
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = initialDeviceBrightness;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      await _sendLifecycle(tester, AppLifecycleState.resumed);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageAccessProvider.overrideWithValue(
              DriftStorageAccess(
                () async => database,
                releaseDatabase: database.close,
              ),
            ),
            appearanceRepositoryProvider.overrideWithValue(repository),
            petRepositoryProvider.overrideWithValue(
              DriftPetRepository(
                () async => database,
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
          ],
          child: const KoraApp(),
        ),
      );
      await tester.pumpAndSettle();
      final settingsTab = _tab('Ajustes');
      await tester.tap(settingsTab);
      await tester.pumpAndSettle();
      final settings = tester.element(find.byType(SettingsScreen));
      expect(Theme.of(settings).brightness, initialDeviceBrightness);

      await _resumeAfterBrightnessChange(
        tester,
        initialDeviceBrightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      );

      expect(tester.element(find.byType(SettingsScreen)), same(settings));
      expect(
        Theme.of(settings).colorScheme.surface,
        expectedTheme.colorScheme.surface,
      );
      expect(find.byIcon(Icons.settings), findsOneWidget);
      expect(
        tester.getSemantics(settingsTab),
        isSemantics(label: 'Ajustes', isSelected: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(_tab('Inicio')),
        isSemantics(label: 'Inicio', isSelected: false, hasTapAction: true),
      );
      final selectedOption = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.checked == true,
        ),
      );
      expect(selectedOption, findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  }

  for (final (state, message) in [
    (StartupBlocked.checking, 'Abriendo los datos del dispositivo'),
    (
      StartupBlocked.readUnavailable,
      'No se pudo acceder a los datos de este dispositivo',
    ),
  ]) {
    testWidgets(
      'the first resumed frame follows the device during ${state.name}',
      (tester) async {
        final platform = tester.platformDispatcher;
        platform.platformBrightnessTestValue = Brightness.dark;
        addTearDown(platform.clearPlatformBrightnessTestValue);
        await _sendLifecycle(tester, AppLifecycleState.resumed);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              startupControllerProvider.overrideWith(
                () => _FixedStartup(state),
              ),
            ],
            child: const KoraApp(),
          ),
        );
        final status = tester.element(find.text(message));
        expect(
          Theme.of(status).colorScheme.surface,
          KoraTheme.dark.colorScheme.surface,
        );

        await _resumeAfterBrightnessChange(tester, Brightness.light);

        expect(tester.element(find.text(message)), same(status));
        expect(
          Theme.of(status).colorScheme.surface,
          KoraTheme.light.colorScheme.surface,
        );
        expect(_tab('Ajustes'), findsNothing);
      },
    );
  }
}

// A two-pixel square JPEG returned by the photo channel.
const _jpeg =
    '/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAMCAgMCAgMDAwMEAwMEBQgFBQQEBQoHBwYIDAoMDAsK'
    'CwsNDhIQDQ4RDgsLEBYQERMUFRUVDA8XGBYUGBIUFRT/2wBDAQMEBAUEBQkFBQkUDQsNFBQUFBQU'
    'FBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBT/wAARCAACAAIDASIA'
    'AhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQA'
    'AAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3'
    'ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWm'
    'p6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEA'
    'AwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSEx'
    'BhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElK'
    'U1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3'
    'uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD8qqKK'
    'KAP/2Q==';

Finder _tab(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.role == SemanticsRole.tab &&
      widget.properties.label == label,
);

Future<void> _resumeAfterBrightnessChange(
  WidgetTester tester,
  Brightness brightness,
) async {
  await _sendLifecycle(tester, AppLifecycleState.paused);
  expect(tester.binding.framesEnabled, isFalse);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  await _sendLifecycle(tester, AppLifecycleState.resumed);
  expect(tester.binding.framesEnabled, isTrue);
  await tester.pump();
}

Future<void> _sendLifecycle(
  WidgetTester tester,
  AppLifecycleState state,
) async {
  final channel = SystemChannels.lifecycle;
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMessage(state.toString()),
    null,
  );
}

class _FixedStartup extends StartupController {
  _FixedStartup(this._startup);

  final StartupBlocked _startup;

  @override
  StartupState build() => _startup;
}
