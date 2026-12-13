import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/pets/domain/pet_draft.dart';
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/pets/presentation/pet_detail_screen.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;
  late DriftPetRepository repository;
  late Future<AppDatabase> Function() openDatabase;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    openDatabase = () async => database;
    repository = DriftPetRepository(
      () => openDatabase(),
      countGraphemes: (text) => text.characters.length,
      localToday: DateTime.now,
    );
  });

  Future<int> seed() async {
    final result = await repository.create(
      const PetDraft(name: 'Luna', species: PetSpecies.cat),
    );
    return (result as PetWriteSuccess).id;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  }

  Widget host(int id, {ValueChanged<PetProfile>? onEdit}) => ProviderScope(
    overrides: [petRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      theme: KoraTheme.light,
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    PetDetailScreen(petId: id, onEdit: onEdit ?? (_) {}),
              ),
            ),
            child: const Text('Open test route'),
          ),
        ),
      ),
    ),
  );

  testWidgets(
    'detail waits, shows unknown fields and reflects committed edits',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(260, 420);
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final id = await seed();
      final gate = Completer<AppDatabase>();
      openDatabase = () => gate.future;
      final edits = <PetProfile>[];
      await tester.pumpWidget(host(id, onEdit: edits.add));
      await tester.tap(find.text('Open test route'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Consultando la ficha'), findsOneWidget);
      expect(find.text('Editar mascota'), findsNothing);

      gate.complete(database);
      await tester.pumpAndSettle();
      expect(find.text('Luna'), findsOneWidget);
      expect(find.text('Gato'), findsOneWidget);
      expect(find.text('Sin especificar'), findsNWidgets(3));

      final saved = await repository.update(
        id,
        const PetDraft(
          name: 'Nora',
          species: PetSpecies.other,
          otherSpecies: 'Conejo',
          breed: 'Belier',
          sex: PetSex.female,
          birthDate: '2020-02-29',
        ),
      );
      expect(saved, isA<PetWriteSuccess>());
      await tester.pumpAndSettle();
      expect(find.text('Luna'), findsNothing);
      expect(find.text('Nora'), findsOneWidget);
      expect(find.text('Conejo'), findsOneWidget);
      expect(find.text('Belier'), findsOneWidget);
      expect(find.text('Hembra'), findsOneWidget);
      expect(find.textContaining('2020'), findsOneWidget);

      final edit = find.widgetWithText(FilledButton, 'Editar mascota');
      await tester.ensureVisible(edit);
      await tester.pumpAndSettle();
      expect(edit.hitTestable(), findsOneWidget);
      expect(tester.getSize(edit).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(edit);
      expect(edits.single.id, id);
      expect(edits.single.name, 'Nora');
      await close(tester);
    },
  );

  testWidgets('an unreadable profile can retry and return to its caller', (
    tester,
  ) async {
    final id = await seed();
    await database.customStatement('PRAGMA ignore_check_constraints = ON');
    await database.customStatement("UPDATE pets SET sex = 'unknown'");

    await tester.pumpWidget(host(id));
    await tester.tap(find.text('Open test route'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo abrir la ficha'), findsOneWidget);
    expect(find.text('Editar mascota'), findsNothing);

    await database.customStatement("UPDATE pets SET sex = 'female'");
    await tester.tap(find.widgetWithText(FilledButton, 'Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Luna'), findsOneWidget);
    expect(find.text('Hembra'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Open test route'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a missing profile is distinct and can be retried', (
    tester,
  ) async {
    await tester.pumpWidget(host(99));
    await tester.tap(find.text('Open test route'));
    await tester.pumpAndSettle();
    expect(find.text('No se encontró la ficha'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Reintentar'), findsOneWidget);
    expect(find.byTooltip('Volver'), findsOneWidget);
    await close(tester);
  });
}
