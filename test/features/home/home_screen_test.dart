import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/home/data/drift_home_repository.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/shared/widgets/section_layout.dart';
import 'package:material_ui/material_ui.dart';

const _loading = 'Consultando las mascotas';
const _empty = 'Aún no tienes mascotas registradas';
const _failed = 'No se pudo consultar si hay mascotas registradas';
const _openSettings = 'Abrir Ajustes';
const _retry = 'Reintentar';

void main() {
  late AppDatabase database;
  late List<Completer<void>> queries;
  late int storageChecks;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    queries = [];
    storageChecks = 0;
  });

  Widget app() => ProviderScope(
    overrides: [
      storageAccessProvider.overrideWithValue(
        DriftStorageAccess(() async {
          storageChecks++;
          return database;
        }, releaseDatabase: database.close),
      ),
      appearanceRepositoryProvider.overrideWithValue(
        DriftAppearanceRepository(() async => database),
      ),
      homeRepositoryProvider.overrideWithValue(
        DriftHomeRepository(() async {
          final query = Completer<void>();
          queries.add(query);
          await query.future;
          return database;
        }),
      ),
    ],
    child: const KoraApp(),
  );

  testWidgets('an empty query enables Open Settings in Spanish', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    platform.localesTestValue = const [Locale('en', 'US')];
    addTearDown(platform.clearLocalesTestValue);

    await tester.pumpWidget(app());
    expect(find.text('Abriendo los datos del dispositivo'), findsOneWidget);
    expect(queries, isEmpty);
    await tester.pump();

    expect(queries, hasLength(1));
    expect(find.text(_loading), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(find.text(_openSettings), findsNothing);
    expect(find.text(_retry), findsNothing);

    queries.single.complete();
    await tester.pumpAndSettle();
    expect(find.text(_empty), findsOneWidget);
    expect(find.text(_loading), findsNothing);
    expect(find.text(_failed), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel(_openSettings)),
      isSemantics(label: _openSettings, isButton: true, hasTapAction: true),
    );

    await tester.tap(find.widgetWithText(FilledButton, _openSettings));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SectionLayout, 'Ajustes'), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    _expectSelected(tester, 'Ajustes', selected: true);
    _expectSelected(tester, 'Inicio', selected: false);

    await tester.tap(_tab('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text(_empty), findsOneWidget);
    _expectSelected(tester, 'Inicio', selected: true);
  });

  testWidgets(
    'retry reads only Home and recovers after the table is restored',
    (tester) async {
      await database.customStatement(
        'ALTER TABLE pets RENAME TO unavailable_pets',
      );

      await tester.pumpWidget(app());
      await tester.pump();
      queries.single.complete();
      await tester.pumpAndSettle();

      final retry = find.widgetWithText(FilledButton, _retry);
      expect(find.text(_failed), findsOneWidget);
      expect(find.text(_empty), findsNothing);
      expect(find.text(_openSettings), findsNothing);
      expect(retry, findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel(_failed)),
        isSemantics(label: _failed, isLiveRegion: true),
      );

      await tester.tap(_tab('Ajustes'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(SectionLayout, 'Ajustes'), findsOneWidget);
      await tester.tap(_tab('Inicio'));
      await tester.pumpAndSettle();
      expect(retry, findsOneWidget);
      expect(queries, hasLength(1));

      await tester.tap(retry);
      await tester.tap(retry);
      await tester.pump();
      expect(queries, hasLength(2));
      expect(find.text(_loading), findsOneWidget);
      expect(retry, findsNothing);
      expect(find.text(_empty), findsNothing);
      _expectSelected(tester, 'Inicio', selected: true);
      expect(_tab('Ajustes').hitTestable(), findsOneWidget);

      queries.last.complete();
      await tester.pumpAndSettle();
      expect(find.text(_failed), findsOneWidget);
      expect(retry, findsOneWidget);

      await database.customStatement(
        'ALTER TABLE unavailable_pets RENAME TO pets',
      );
      await tester.tap(retry);
      await tester.pump();
      expect(queries, hasLength(3));
      expect(find.text(_loading), findsOneWidget);
      expect(find.text(_empty), findsNothing);

      await tester.tap(_tab('Ajustes'));
      await tester.pumpAndSettle();
      queries.last.complete();
      await tester.pumpAndSettle();
      _expectSelected(tester, 'Ajustes', selected: true);
      expect(find.text(_empty), findsNothing);

      await tester.tap(_tab('Inicio'));
      await tester.pumpAndSettle();
      expect(find.text(_empty), findsOneWidget);
      expect(find.text(_openSettings), findsOneWidget);
      expect(find.text(_failed), findsNothing);
      expect(retry, findsNothing);
      expect(queries, hasLength(3));
      expect(storageChecks, 1);
      _expectSelected(tester, 'Inicio', selected: true);
    },
  );
}

Finder _tab(String label) => find.byWidgetPredicate(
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
    tester.getSemantics(_tab(label)),
    isSemantics(label: label, isSelected: selected, hasTapAction: true),
  );
}
