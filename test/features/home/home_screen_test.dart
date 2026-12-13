import 'dart:async';
import 'dart:convert';
import 'dart:ui' show SemanticsRole;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/shared/widgets/section_layout.dart';
import 'package:material_ui/material_ui.dart';

const _loading = 'Consultando las mascotas';
const _empty = 'Aún no tienes mascotas registradas';
const _failed = 'No se pudo consultar la lista de mascotas';
const _oneUnreadable = 'No se pudo abrir 1 ficha';
const _twoUnreadable = 'No se pudieron abrir 2 fichas';
const _register = 'Registrar mascota';
const _retry = 'Reintentar';

void main() {
  late AppDatabase database;
  late List<Completer<void>> queries;
  late _ObservedPets pets;
  late int storageChecks;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    queries = [];
    pets = _ObservedPets(() async {
      final query = Completer<void>();
      queries.add(query);
      await query.future;
      return database;
    });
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
      petRepositoryProvider.overrideWithValue(pets),
    ],
    child: const KoraApp(),
  );

  Future<void> openList(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.pump();
    queries.single.complete();
    await tester.pumpAndSettle();
  }

  Future<void> closeList(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  }

  testWidgets('shows sorted profiles and announces each ordinal once', (
    tester,
  ) async {
    final thumbnail = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    await database.customStatement(
      "INSERT INTO pets (name, species, photo_jpeg, thumbnail_jpeg) "
      "VALUES ('Luna', 'cat', ?, ?)",
      [thumbnail, thumbnail],
    );
    await database.customStatement(
      "INSERT INTO pets (name, species, other_species) VALUES ('Bruno', 'other', 'Conejo')",
    );
    await database.customStatement(
      "INSERT INTO pets (name, species) VALUES ('Luna', 'cat')",
    );
    await openList(tester);

    expect(find.text(_empty), findsNothing);
    expect(find.text(_retry), findsNothing);
    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Conejo'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    for (final ordinal in ['1 de 2', '2 de 2']) {
      expect(find.text('Gato, $ordinal'), findsOneWidget);
      final label = 'Luna, Gato, $ordinal';
      final row = find.bySemanticsLabel(label);
      expect(row, findsOneWidget);
      expect(
        tester.getSemantics(row),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
      final vaccines = find.bySemanticsLabel('Vacunas de $label');
      expect(vaccines, findsOneWidget);
      expect(
        tester.getSemantics(vaccines),
        isSemantics(
          label: 'Vacunas de $label',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(find.descendant(of: row, matching: vaccines), findsNothing);
    }
    expect(
      tester.getTopLeft(find.text('Bruno')).dy,
      lessThan(tester.getTopLeft(find.text('Gato, 1 de 2')).dy),
    );
    expect(_tab('Ajustes').hitTestable(), findsOneWidget);
    await closeList(tester);
  });

  testWidgets(
    'partial results keep readable rows and retry replaces the stream',
    (tester) async {
      await database.customStatement('PRAGMA ignore_check_constraints = ON');
      await database.customStatement(
        "INSERT INTO pets (name, species) VALUES ('Luna', 'cat'), ('Nora', 'unknown')",
      );
      await openList(tester);
      expect(find.text('Luna'), findsOneWidget);
      expect(find.text('Nora'), findsNothing);
      expect(find.text(_empty), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel(_oneUnreadable)),
        isSemantics(label: _oneUnreadable, isLiveRegion: true),
      );
      final oldFeed = pets.feeds.single;
      final retry = find.widgetWithText(FilledButton, _retry);
      await tester.tap(retry);
      await tester.tap(retry);
      await tester.pump();
      expect(pets.feeds, hasLength(2));
      expect(pets.active, 1);
      expect(pets.peakActive, 1);
      expect(find.text(_loading), findsOneWidget);
      oldFeed.controller.add(oldFeed.last!);
      await tester.pump();
      expect(find.text(_loading), findsOneWidget);
      expect(find.text(_oneUnreadable), findsNothing);
      expect(_tab('Ajustes').hitTestable(), findsOneWidget);

      await (database.update(database.pets)
            ..where((row) => row.name.equals('Nora')))
          .write(const PetsCompanion(species: Value('dog')));
      queries.last.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Nora, Perro'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);
      expect(find.text(_retry), findsNothing);
      oldFeed.controller.add(oldFeed.last!);
      await tester.pump();
      expect(find.text(_oneUnreadable), findsNothing);
      expect(find.text('Nora'), findsOneWidget);
      await closeList(tester);
    },
  );

  testWidgets('all unreadable rows show a counted failure instead of empty', (
    tester,
  ) async {
    await database.customStatement('PRAGMA ignore_check_constraints = ON');
    await database.customStatement(
      "INSERT INTO pets (name, species) VALUES ('Luna', 'unknown'), ('Nora', 'unknown')",
    );
    await openList(tester);

    expect(find.text(_twoUnreadable), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(find.text('Luna'), findsNothing);
    expect(find.text('Nora'), findsNothing);
    expect(find.widgetWithText(FilledButton, _retry), findsOneWidget);
    expect(_tab('Ajustes').hitTestable(), findsOneWidget);
    await closeList(tester);
  });

  testWidgets('an empty query enables registration in Spanish', (tester) async {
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
    expect(find.text(_register), findsNothing);
    expect(find.text(_retry), findsNothing);

    queries.single.complete();
    await tester.pumpAndSettle();
    expect(find.text(_empty), findsOneWidget);
    expect(find.text(_loading), findsNothing);
    expect(find.text(_failed), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel(_register)),
      isSemantics(label: _register, isButton: true, hasTapAction: true),
    );

    expect(find.byType(FilledButton), findsOneWidget);
    await tester.tap(_tab('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SectionLayout, 'Ajustes'), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    _expectSelected(tester, 'Ajustes', selected: true);
    _expectSelected(tester, 'Inicio', selected: false);

    await tester.tap(_tab('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text(_empty), findsOneWidget);
    _expectSelected(tester, 'Inicio', selected: true);
    await closeList(tester);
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
      expect(find.text(_register), findsNothing);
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
      expect(find.text(_register), findsOneWidget);
      expect(find.text(_failed), findsNothing);
      expect(retry, findsNothing);
      expect(queries, hasLength(3));
      expect(storageChecks, 1);
      _expectSelected(tester, 'Inicio', selected: true);
      await closeList(tester);
    },
  );
}

class _ListFeed {
  _ListFeed(this.controller);

  final MultiStreamController<PetListSnapshot> controller;
  PetListSnapshot? last;
}

class _ObservedPets extends DriftPetRepository {
  _ObservedPets(Future<AppDatabase> Function() open)
    : super(
        open,
        countGraphemes: (text) => text.characters.length,
        localToday: DateTime.now,
      );

  final feeds = <_ListFeed>[];
  int active = 0;
  int peakActive = 0;

  @override
  Stream<PetListSnapshot> watchList() => Stream.multi((controller) {
    final feed = _ListFeed(controller);
    feeds.add(feed);
    active++;
    if (active > peakActive) peakActive = active;
    final subscription = super.watchList().listen(
      (snapshot) {
        feed.last = snapshot;
        controller.add(snapshot);
      },
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = () {
      active--;
      return subscription.cancel();
    };
  });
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
