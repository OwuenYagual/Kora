import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/shared/theme/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

const _appearance = 'Apariencia';
const _system = 'Sistema';
const _light = 'Claro';
const _dark = 'Oscuro';
const _saving = 'Guardando la apariencia';
const _failed = 'No se guardó el cambio de apariencia';
const _readWarning =
    'No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo';

void main() {
  late AppDatabase database;
  late DriftAppearanceRepository stored;
  late _PendingWrites repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    stored = DriftAppearanceRepository(() async => database);
    repository = _PendingWrites(stored);
  });

  Widget app() => ProviderScope(
    overrides: [
      storageAccessProvider.overrideWithValue(
        DriftStorageAccess(
          () async => database,
          releaseDatabase: database.close,
        ),
      ),
      petRepositoryProvider.overrideWithValue(
        DriftPetRepository(
          () async => database,
          countGraphemes: (text) => text.characters.length,
          localToday: DateTime.now,
        ),
      ),
      appearanceRepositoryProvider.overrideWithValue(repository),
    ],
    child: const KoraApp(),
  );

  testWidgets('Settings retries a failed save before applying Dark', (
    tester,
  ) async {
    await stored.save(AppearanceChoice.light);
    final platform = tester.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.dark;
    platform.localesTestValue = const [Locale('en', 'US')];
    addTearDown(platform.clearPlatformBrightnessTestValue);
    addTearDown(platform.clearLocalesTestValue);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Abrir Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text(_appearance), findsOneWidget);
    _expectSelection(tester, _light);
    expect(_brightness(tester), Brightness.light);

    await database.customStatement('PRAGMA query_only = ON');
    await tester.tap(_option(_dark));
    await tester.pump();
    _expectSaving(tester, _light);
    await tester.tap(_option(_system));
    await tester.tap(_option(_dark));
    expect(repository.writes, [AppearanceChoice.dark]);
    expect(_brightness(tester), Brightness.light);

    repository.gates.single.complete();
    await tester.pumpAndSettle();
    _expectSelection(tester, _light);
    expect(_brightness(tester), Brightness.light);
    expect(find.text(_saving), findsNothing);
    expect(find.text(_failed), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    final retry = find.widgetWithText(FilledButton, 'Reintentar');
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Reintentar guardar la apariencia'),
      ),
      isSemantics(
        label: 'Reintentar guardar la apariencia',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      await database.select(database.appearancePreference).getSingle(),
      isA<AppearancePreferenceData>().having(
        (row) => row.mode,
        'mode',
        'light',
      ),
    );

    await database.customStatement('PRAGMA query_only = OFF');
    await tester.tap(retry);
    await tester.tap(retry);
    await tester.pump();
    expect(repository.writes, [AppearanceChoice.dark, AppearanceChoice.dark]);
    _expectSaving(tester, _light);
    expect(retry, findsNothing);
    expect(find.text(_failed), findsNothing);

    repository.gates.last.complete();
    await tester.pumpAndSettle();
    _expectSelection(tester, _dark);
    expect(_brightness(tester), Brightness.dark);
    expect(retry, findsNothing);
    expect(find.text(_saving), findsNothing);
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pump();
    expect(_brightness(tester), Brightness.dark);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Abrir Ajustes'));
    await tester.pumpAndSettle();
    _expectSelection(tester, _dark);
    expect(_brightness(tester), Brightness.dark);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'explicit System replaces an unreadable preference after commit',
    (tester) async {
      final preferences = database.appearancePreference;
      await database
          .into(preferences)
          .insert(
            AppearancePreferenceCompanion.insert(
              mode: 'unknown',
              updatedAtUtcMs: 123,
            ),
          );
      final original = await database.select(preferences).getSingle();
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Abrir Ajustes'));
      await tester.pumpAndSettle();
      _expectSelection(tester, _system);
      expect(find.text(_readWarning), findsOneWidget);
      expect(_brightness(tester), Brightness.light);
      expect(repository.writes, isEmpty);

      await tester.tap(_option(_system));
      await tester.pump();
      _expectSaving(tester, _system);
      expect(find.text(_readWarning), findsOneWidget);
      expect(await database.select(preferences).getSingle(), original);

      platform.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      expect(_brightness(tester), Brightness.dark);
      repository.gates.single.complete();
      await tester.pumpAndSettle();
      expect(repository.writes, [AppearanceChoice.system]);
      _expectSelection(tester, _system);
      expect(find.text(_readWarning), findsNothing);
      expect(find.text(_saving), findsNothing);
      expect(_brightness(tester), Brightness.dark);
      final saved = await database.select(preferences).getSingle();
      expect(saved.mode, 'system');
      expect(saved.updatedAtUtcMs, greaterThan(original.updatedAtUtcMs));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.text(_appearance))).brightness;

Finder _option(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.inMutuallyExclusiveGroup == true,
  ),
);

void _expectSelection(
  WidgetTester tester,
  String selection, {
  bool enabled = true,
}) {
  for (final label in [_system, _light, _dark]) {
    final option = _option(label);
    expect(
      tester.getSemantics(option),
      isSemantics(
        label: label,
        hasCheckedState: true,
        isChecked: label == selection,
        isInMutuallyExclusiveGroup: true,
        hasEnabledState: true,
        isEnabled: enabled,
        hasTapAction: enabled,
      ),
    );
    expect(
      find.descendant(of: option, matching: find.byIcon(Icons.check)),
      label == selection ? findsOneWidget : findsNothing,
    );
    expect(
      tester.getSize(option).shortestSide,
      greaterThanOrEqualTo(DesignTokens.minimumTapTarget),
    );
  }
}

void _expectSaving(WidgetTester tester, String selection) {
  _expectSelection(tester, selection, enabled: false);
  expect(find.text(_saving), findsOneWidget);
  expect(
    tester.getSemantics(find.bySemanticsLabel(_saving)),
    isSemantics(label: _saving, isLiveRegion: true),
  );
}

class _PendingWrites implements AppearanceRepository {
  _PendingWrites(this._stored);

  final AppearanceRepository _stored;
  final writes = <AppearanceChoice>[];
  final gates = <Completer<void>>[];

  @override
  Future<AppearancePreferenceRead> read() => _stored.read();

  @override
  Future<void> save(AppearanceChoice choice) async {
    writes.add(choice);
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    await _stored.save(choice);
  }
}
