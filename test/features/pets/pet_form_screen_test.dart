import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/pets/domain/pet_draft.dart';
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/pets/presentation/pet_form_screen.dart';
import 'package:kora/l10n/app_localizations.dart';
import 'package:kora/shared/theme/kora_theme.dart';
import 'package:material_ui/material_ui.dart';

const _name = ValueKey('pet-name');
const _species = ValueKey('pet-species');
const _breed = ValueKey('pet-breed');
const _birthDate = ValueKey('pet-birth-date');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const channel = MethodChannel('kora/pet_photo');
  final preview = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );
  late AppDatabase database;
  late Future<AppDatabase> Function() openDatabase;
  late DriftPetRepository repository;
  late List<int?> routeResults;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    routeResults = [];
    openDatabase = () async => database;
    repository = DriftPetRepository(
      () => openDatabase(),
      countGraphemes: (text) => text.characters.length,
      localToday: () => DateTime(2024, 3, 1),
    );
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'capture');
      return {'photoJpeg': preview, 'thumbnailJpeg': preview};
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> open(
    WidgetTester tester, {
    PetProfile? initial,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [petRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: KoraTheme.light.copyWith(platform: platform),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final result = await Navigator.of(context).push<int>(
                    MaterialPageRoute(
                      builder: (_) => PetFormScreen(initial: initial),
                    ),
                  );
                  routeResults.add(result);
                },
                child: const Text('Open test route'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open test route'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder control) async {
    await tester.ensureVisible(control);
    await tester.pumpAndSettle();
    await tester.tap(control);
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester) async {
    await tap(tester, find.widgetWithText(OutlinedButton, 'Añadir foto'));
    expect(find.text('Elegir del dispositivo'), findsOneWidget);
    await tap(tester, find.text('Tomar foto'));
    expect(find.bySemanticsLabel('Foto de la mascota'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as MemoryImage).bytes, preview);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  }

  testWidgets('validation labels fields and keeps their full input', (
    tester,
  ) async {
    await open(tester);
    final name = '👩🏽‍⚕️' * 81;
    await tester.enterText(find.byKey(_name), name);
    await tester.enterText(find.byKey(_birthDate), '2024-02-30');
    await tap(tester, find.widgetWithText(FilledButton, 'Guardar'));

    expect(find.text('Usa hasta 80 caracteres'), findsOneWidget);
    expect(find.text('Completa este campo'), findsOneWidget);
    expect(find.text('Introduce una fecha válida'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(_name)).controller!.text, name);
    expect(
      tester.widget<TextField>(find.byKey(_birthDate)).controller!.text,
      '2024-02-30',
    );
    expect(routeResults, isEmpty);
    expect(await database.select(database.pets).get(), isEmpty);
    await close(tester);
  });

  testWidgets(
    'a pending photo prompts for discard from the button and system Back',
    (tester) async {
      await open(tester);
      await capture(tester);
      await tap(tester, find.byTooltip('Volver'));
      expect(find.text('¿Descartar cambios?'), findsOneWidget);
      await tap(tester, find.text('Seguir editando'));
      expect(find.bySemanticsLabel('Foto de la mascota'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar cambios?'), findsOneWidget);
      await tap(tester, find.text('Descartar cambios'));
      expect(find.text('Open test route'), findsOneWidget);
      expect(routeResults, [null]);
      expect(await database.select(database.pets).get(), isEmpty);
      await close(tester);
    },
  );

  testWidgets('the iOS edge swipe asks before discarding the draft', (
    tester,
  ) async {
    await open(tester, platform: TargetPlatform.iOS);
    await tester.enterText(find.byKey(_name), 'Luna');
    await tester.pump();

    await tester.dragFrom(const Offset(8, 180), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar cambios?'), findsOneWidget);
    await tap(tester, find.text('Seguir editando'));
    expect(
      tester.widget<TextField>(find.byKey(_name)).controller!.text,
      'Luna',
    );
    expect(routeResults, isEmpty);
    await close(tester);
  });

  testWidgets(
    'editing prefills the form and a failed write retries the same draft',
    (tester) async {
      final created = await repository.create(
        const PetDraft(
          name: 'Luna',
          species: PetSpecies.cat,
          breed: 'Siamés',
          sex: PetSex.female,
          birthDate: '2020-02-29',
        ),
      ) as PetWriteSuccess;
      final initial = PetProfile(
        id: created.id,
        name: 'Luna',
        species: PetSpecies.cat,
        breed: 'Siamés',
        sex: PetSex.female,
        birthDate: '2020-02-29',
      );
      await open(tester, initial: initial);
      expect(find.text('Editar mascota'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(_name)).controller!.text,
        'Luna',
      );
      expect(
        tester.widget<TextField>(find.byKey(_breed)).controller!.text,
        'Siamés',
      );
      expect(find.text('Gato'), findsOneWidget);
      expect(find.text('Hembra'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(_birthDate)).controller!.text,
        '2020-02-29',
      );

      await tester.enterText(find.byKey(_name), ' Nora ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await capture(tester);
      await database.customStatement('PRAGMA query_only = ON');
      await tap(tester, find.widgetWithText(FilledButton, 'Guardar'));
      expect(find.text('No se guardó la ficha'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(_name)).controller!.text,
        ' Nora ',
      );
      expect(find.bySemanticsLabel('Foto de la mascota'), findsOneWidget);
      expect(
        (await database.select(database.pets).getSingle()).photoJpeg,
        isNull,
      );
      expect(routeResults, isEmpty);

      await database.customStatement('PRAGMA query_only = OFF');
      final gate = Completer<AppDatabase>();
      openDatabase = () => gate.future;
      final retry = find.widgetWithText(FilledButton, 'Reintentar');
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pump();
      expect(find.text('Guardando…'), findsOneWidget);
      expect(find.byType(PetFormScreen), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(_name)).enabled, isFalse);

      await tester.tap(find.byTooltip('Volver'));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(PetFormScreen), findsOneWidget);
      expect(find.text('¿Descartar cambios?'), findsNothing);
      expect(routeResults, isEmpty);

      gate.complete(database);
      await tester.pumpAndSettle();
      expect(find.text('Open test route'), findsOneWidget);
      expect(routeResults, [created.id]);
      final saved = await database.select(database.pets).getSingle();
      expect(saved.name, 'Nora');
      expect(saved.photoJpeg, preview);
      expect(saved.thumbnailJpeg, preview);
      await close(tester);
    },
  );

  testWidgets(
    'a narrow form can reach required fields and Save at large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(260, 420);
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      expect(find.text('Nombre (campo obligatorio)'), findsOneWidget);

      final species = find.byKey(_species);
      await tester.ensureVisible(species);
      await tester.pumpAndSettle();
      expect(tester.getSize(species).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(species);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perro').last);
      await tester.pumpAndSettle();

      final save = find.widgetWithText(FilledButton, 'Guardar');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      expect(tester.getSize(save).shortestSide, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );
}
