import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/app/navigation_shell.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/startup/domain/storage_access.dart';
import 'package:kora/features/startup/presentation/startup_gate.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:material_ui/material_ui.dart';

const _checkingText = 'Abriendo los datos del dispositivo';
const _readFailureText = 'No se pudo acceder a los datos de este dispositivo';
const _writeFailureText = 'No se pueden guardar cambios en este dispositivo';
const _timedOutText = 'No se pudo confirmar el acceso a los datos a tiempo';
const _retryText = 'Reintentar';

void main() {
  testWidgets(
    'the first frame shows the Spanish access check and follows the device theme',
    (tester) async {
      final platform = tester.platformDispatcher;
      platform.localesTestValue = const [Locale('en', 'US')];
      platform.platformBrightnessTestValue = Brightness.dark;
      addTearDown(platform.clearLocalesTestValue);
      addTearDown(platform.clearPlatformBrightnessTestValue);
      final storage = _ControlledStorage();

      await tester.pumpWidget(_withStorage(storage));

      expect(storage.checks, hasLength(1));
      expect(find.text(_checkingText), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(_retryText), findsNothing);
      expect(find.byType(NavigationShell), findsNothing);
      expect(
        _surface(tester, _checkingText),
        KoraTheme.dark.colorScheme.surface,
      );

      platform.platformBrightnessTestValue = Brightness.light;
      await tester.pump();
      expect(
        _surface(tester, _checkingText),
        KoraTheme.light.colorScheme.surface,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final (failure, message) in [
    (StorageAccessResult.readUnavailable, _readFailureText),
    (StorageAccessResult.writeUnavailable, _writeFailureText),
    (null, _timedOutText),
  ]) {
    testWidgets(
      'the access screen presents ${failure?.name ?? 'the timeout'} with Retry',
      (tester) async {
        final platform = tester.platformDispatcher;
        platform.platformBrightnessTestValue = Brightness.light;
        addTearDown(platform.clearPlatformBrightnessTestValue);
        final storage = _ControlledStorage();
        await tester.pumpWidget(_withStorage(storage));

        if (failure == null) {
          await tester.pump(const Duration(milliseconds: 9999));
          expect(find.text(_checkingText), findsOneWidget);
          await tester.pump(const Duration(milliseconds: 1));
        } else {
          storage.checks.single.complete(failure);
          await tester.pump();
        }

        expect(find.text(message), findsOneWidget);
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text(_checkingText), findsNothing);
        expect(find.byType(NavigationShell), findsNothing);
        expect(find.text('Inicio'), findsNothing);
        expect(find.text('Ajustes'), findsNothing);
        expect(
          tester.getSemantics(find.bySemanticsLabel(_retryText)),
          isSemantics(label: _retryText, isButton: true, hasTapAction: true),
        );

        expect(_surface(tester, message), KoraTheme.light.colorScheme.surface);
        platform.platformBrightnessTestValue = Brightness.dark;
        await tester.pump();
        expect(_surface(tester, message), KoraTheme.dark.colorScheme.surface);
      },
    );
  }

  testWidgets(
    'repeated Retry taps start a single check and a new failure offers Retry again',
    (tester) async {
      final storage = _ControlledStorage();
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await tester.pumpWidget(_withStorage(storage, database: database));
      storage.checks.single.complete(StorageAccessResult.writeUnavailable);
      await tester.pump();

      final retry = find.widgetWithText(FilledButton, _retryText);
      await tester.tap(retry);
      await tester.tap(retry);
      await tester.pump();
      expect(storage.checks, hasLength(2));
      expect(find.text(_checkingText), findsOneWidget);
      expect(retry, findsNothing);
      expect(find.byType(NavigationShell), findsNothing);

      storage.checks.last.complete(StorageAccessResult.readUnavailable);
      await tester.pump();
      expect(find.text(_readFailureText), findsOneWidget);
      expect(retry, findsOneWidget);

      await tester.tap(retry);
      await tester.pump();
      storage.checks.last.complete(StorageAccessResult.confirmed);
      await tester.pumpAndSettle();
      expect(storage.checks, hasLength(3));
      expect(find.text(_checkingText), findsNothing);
      expect(find.text(_readFailureText), findsNothing);
      expect(find.byType(NavigationShell), findsOneWidget);
      expect(retry, findsNothing);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('the gate builds its child only once access is ready', (
    tester,
  ) async {
    final storage = _ControlledStorage();
    const contentKey = ValueKey('ready-content');
    await tester.pumpWidget(
      _withStorage(
        storage,
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StartupGate(child: SizedBox.expand(key: contentKey)),
        ),
      ),
    );
    expect(find.byKey(contentKey, skipOffstage: false), findsNothing);
    storage.checks.single.complete(StorageAccessResult.confirmed);
    await tester.pump();
    expect(find.byKey(contentKey), findsOneWidget);
  });
}

Color _surface(WidgetTester tester, String message) =>
    Theme.of(tester.element(find.text(message))).colorScheme.surface;

Widget _withStorage(
  _ControlledStorage storage, {
  AppDatabase? database,
  Widget child = const KoraApp(),
}) => ProviderScope(
  overrides: [
    storageAccessProvider.overrideWithValue(storage),
    appearanceRepositoryProvider.overrideWithValue(const _DarkAppearance()),
    if (database != null)
      petRepositoryProvider.overrideWithValue(
        DriftPetRepository(
          () async => database,
          countGraphemes: (text) => text.characters.length,
          localToday: DateTime.now,
        ),
      ),
  ],
  child: child,
);

class _ControlledStorage implements StorageAccess {
  final checks = <Completer<StorageAccessResult>>[];

  @override
  Future<StorageAccessResult> check() {
    final check = Completer<StorageAccessResult>();
    checks.add(check);
    return check.future;
  }

  @override
  Future<void> release() async {}
}

class _DarkAppearance implements AppearanceRepository {
  const _DarkAppearance();

  @override
  Future<AppearancePreferenceRead> read() async =>
      const SavedAppearancePreference(AppearanceChoice.dark);

  @override
  Future<void> save(AppearanceChoice choice) async {
    fail('Startup must not write the appearance preference');
  }
}
