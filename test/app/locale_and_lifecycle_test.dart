import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:kora/l10n/app_localizations.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
