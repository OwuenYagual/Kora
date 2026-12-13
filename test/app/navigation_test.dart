import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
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
import 'package:kora/shared/theme/design_tokens.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:kora/shared/widgets/section_layout.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
  });

  Widget appWith(_PendingStorage access) => ProviderScope(
    overrides: [
      storageAccessProvider.overrideWithValue(access),
      appearanceRepositoryProvider.overrideWithValue(
        const _SavedLightAppearance(),
      ),
      petRepositoryProvider.overrideWithValue(
        DriftPetRepository(
          () async => database,
          countGraphemes: (text) => text.characters.length,
          localToday: DateTime.now,
        ),
      ),
    ],
    child: const KoraApp(),
  );

  testWidgets('registration saves from empty Home and discards from list', (
    tester,
  ) async {
    final access = _PendingStorage()
      ..result.complete(StorageAccessResult.confirmed);
    await tester.pumpWidget(appWith(access));
    await tester.pumpAndSettle();
    await _tap(tester, 'Registrar mascota');
    _expectRoute(tester, '/pets/new');
    await tester.enterText(find.byType(EditableText).first, 'Luna');
    await tester.pump();
    final species = find.text('Elige la especie');
    await tester.ensureVisible(species);
    await tester.tapAt(tester.getCenter(species));
    await tester.pumpAndSettle();
    await _tap(tester, 'Gato');
    await _tap(tester, 'Guardar');
    _expectSelected(tester, 'Inicio', selected: true);
    expect(find.text('Luna'), findsOneWidget);

    await _tap(tester, 'Registrar mascota');
    _expectRoute(tester, '/pets/new');
    await tester.enterText(find.byType(EditableText).first, 'Sol');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, 'Descartar cambios');
    _expectSelected(tester, 'Inicio', selected: true);
    expect(find.text('Sol'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'editing by ID returns to the same live detail on discard and save',
    (tester) async {
      await database.customStatement(
        "INSERT INTO pets (id, name, species) VALUES (42, 'Luna', 'cat')",
      );
      final access = _PendingStorage()
        ..result.complete(StorageAccessResult.confirmed);
      await tester.pumpWidget(appWith(access));
      await tester.pumpAndSettle();
      await _tap(tester, 'Luna');
      _expectRoute(tester, '/pets/42');
      final detail = tester.element(find.byType(SectionLayout));
      for (final save in [false, true]) {
        await _tap(tester, 'Editar mascota');
        _expectRoute(tester, '/pets/42/edit');
        await tester.enterText(find.byType(EditableText).first, 'Sol');
        await tester.pump();
        if (!save) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        await _tap(tester, save ? 'Guardar' : 'Descartar cambios');
        expect(tester.element(find.byType(SectionLayout)), same(detail));
        expect(find.text(save ? 'Sol' : 'Luna'), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      _expectSelected(tester, 'Inicio', selected: true);
      expect(find.text('Sol'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('confirmed access opens Home with two localized destinations', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    platform.localesTestValue = const [Locale('en', 'US')];
    addTearDown(platform.clearLocalesTestValue);
    final access = _PendingStorage();

    await tester.pumpWidget(appWith(access));
    expect(find.text('Abriendo los datos del dispositivo'), findsOneWidget);
    expect(find.byType(NavigationShell), findsNothing);

    access.result.complete(StorageAccessResult.confirmed);
    await tester.pumpAndSettle();

    expect(_heading('Inicio'), findsOneWidget);
    expect(_heading('Ajustes'), findsNothing);
    _expectSelected(tester, 'Inicio', selected: true);
    _expectSelected(tester, 'Ajustes', selected: false);
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byIcon(Icons.home),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration ==
                  ShapeDecoration(
                    color: KoraTheme.light.colorScheme.primaryContainer,
                    shape: const StadiumBorder(),
                  ),
        ),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'selecting a destination updates the section and Back returns to Home',
    (tester) async {
      final access = _PendingStorage()
        ..result.complete(StorageAccessResult.confirmed);
      await tester.pumpWidget(appWith(access));
      await tester.pumpAndSettle();

      await tester.tap(_destination('Ajustes'));
      await tester.pumpAndSettle();
      expect(_heading('Ajustes'), findsOneWidget);
      expect(_heading('Inicio'), findsNothing);
      expect(find.byIcon(Icons.settings), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      _expectSelected(tester, 'Inicio', selected: false);
      _expectSelected(tester, 'Ajustes', selected: true);

      final settingsSection = tester.element(find.byType(SectionLayout));
      await tester.tap(_destination('Ajustes'));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(SectionLayout)), same(settingsSection));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_heading('Inicio'), findsOneWidget);
      _expectSelected(tester, 'Inicio', selected: true);
      _expectSelected(tester, 'Ajustes', selected: false);
      expect(
        await Navigator.of(tester.element(_heading('Inicio'))).maybePop<void>(),
        isFalse,
      );

      await tester.tap(_destination('Ajustes'));
      await tester.pumpAndSettle();
      await tester.tap(_destination('Inicio'));
      await tester.pumpAndSettle();
      expect(_heading('Inicio'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'bottom destinations grow with enlarged text on a narrow screen',
    (tester) async {
      await tester.runAsync(() async {
        final roboto = FontLoader(DesignTokens.fontFamily)
          ..addFont(rootBundle.load('assets/fonts/roboto/Roboto-Variable.ttf'));
        await roboto.load();
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(240, 360);
      addTearDown(tester.view.reset);
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      addTearDown(platform.clearTextScaleFactorTestValue);
      final access = _PendingStorage()
        ..result.complete(StorageAccessResult.confirmed);
      await tester.pumpWidget(appWith(access));
      await tester.pumpAndSettle();

      final settings = _destination('Ajustes');
      final originalHeight = tester.getSize(settings).height;
      platform.textScaleFactorTestValue = 3;
      await tester.pumpAndSettle();
      expect(tester.getSize(settings).height, greaterThan(originalHeight));
      for (final destination in [_destination('Inicio'), settings]) {
        expect(
          tester.getSize(destination).shortestSide,
          greaterThanOrEqualTo(DesignTokens.minimumTapTarget),
        );
        expect(destination.hitTestable(), findsOneWidget);
      }
      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(_heading('Ajustes'), findsOneWidget);
      _expectSelected(tester, 'Ajustes', selected: true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void _expectRoute(WidgetTester tester, String name) {
  expect(_destination('Inicio'), findsNothing);
  expect(_destination('Ajustes'), findsNothing);
  expect(
    ModalRoute.of(tester.element(find.byType(SectionLayout)))!.settings.name,
    name,
  );
}

Finder _heading(String title) =>
    find.descendant(of: find.byType(SectionLayout), matching: find.text(title));

Finder _destination(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.role == SemanticsRole.tab &&
      widget.properties.label == label,
);

void _expectSelected(
  WidgetTester tester,
  String label, {
  required bool selected,
}) {
  expect(
    tester.getSemantics(_destination(label)),
    isSemantics(label: label, isSelected: selected, hasTapAction: true),
  );
}

class _PendingStorage implements StorageAccess {
  final result = Completer<StorageAccessResult>();

  @override
  Future<StorageAccessResult> check() => result.future;

  @override
  Future<void> release() async {}
}

class _SavedLightAppearance implements AppearanceRepository {
  const _SavedLightAppearance();

  @override
  Future<AppearancePreferenceRead> read() async =>
      const SavedAppearancePreference(AppearanceChoice.light);

  @override
  Future<void> save(AppearanceChoice choice) async {
    fail('Opening a destination must not write the appearance preference');
  }
}
