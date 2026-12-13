import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/pets/data/drift_pet_repository.dart';
import 'package:kora/features/pets/domain/pet_draft.dart';
import 'package:kora/features/pets/domain/pet_photo_source.dart';
import 'package:kora/features/pets/domain/pet_profile.dart';
import 'package:kora/features/pets/domain/pet_repository.dart';
import 'package:kora/features/pets/presentation/pet_form_controller.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const channel = MethodChannel('kora/pet_photo');
  late AppDatabase database;
  late DriftPetRepository repository;
  late ProviderContainer container;
  late Future<AppDatabase> Function() openDatabase;

  final photo = Uint8List.fromList([1, 2, 3]);
  final thumbnail = Uint8List.fromList([4, 5]);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    openDatabase = () async => database;
    repository = DriftPetRepository(
      () => openDatabase(),
      countGraphemes: (text) => text.characters.length,
      localToday: () => DateTime(2024, 3, 1),
    );
    container = ProviderContainer(
      overrides: [petRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<PetProfile> saveInitialProfile() async {
    final result = await repository.create(
      PetDraft(
        name: 'Luna',
        species: PetSpecies.cat,
        photoChange: ReplacePetPhoto(
          PetPhoto(photoJpeg: photo, thumbnailJpeg: thumbnail),
        ),
      ),
    ) as PetWriteSuccess;
    return (await repository.watchById(result.id).first as PetDetailFound)
        .profile;
  }

  test('validation publishes field errors and keeps the raw draft', () async {
    final provider = petFormControllerProvider(PetFormRoute());
    container.listen(provider, (_, _) {});
    final form = container.read(provider.notifier);
    form.edit(
      (draft) => draft.copyWith(
        name: '  ',
        species: () => PetSpecies.other,
        otherSpecies: ' \t ',
        breed: 'x' * 81,
        birthDate: '2024-02-30',
      ),
    );

    await form.submit();

    final state = container.read(provider);
    expect(state.operation, PetFormOperation.idle);
    expect(state.fieldErrors, {
      PetDraftField.name: PetDraftError.missing,
      PetDraftField.otherSpecies: PetDraftError.missing,
      PetDraftField.breed: PetDraftError.tooLong,
      PetDraftField.birthDate: PetDraftError.invalidDate,
    });
    expect(state.draft.name, '  ');
    expect(state.draft.otherSpecies, ' \t ');
    expect(state.draft.breed, 'x' * 81);
    expect(state.draft.birthDate, '2024-02-30');
    expect(await database.select(database.pets).get(), isEmpty);
  });

  test(
    'a pending create blocks changes and publishes one committed ID',
    () async {
      final gate = Completer<AppDatabase>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete(database);
      });
      var openings = 0;
      openDatabase = () {
        openings++;
        return gate.future;
      };
      final provider = petFormControllerProvider(PetFormRoute());
      final completed = <int>[];
      container.listen(provider, (_, state) {
        if (state.writeResult case PetWriteSuccess(:final id)) {
          completed.add(id);
        }
      });
      final form = container.read(provider.notifier);
      form.edit(
        (draft) => draft.copyWith(name: 'Luna', species: () => PetSpecies.cat),
      );

      final saving = form.submit();
      await form.submit();
      form.edit((draft) => draft.copyWith(name: 'Unexpected edit'));
      form.removePhoto();
      final waiting = container.read(provider);
      expect(waiting.operation, PetFormOperation.saving);
      expect(waiting.canLeave, isFalse);
      expect(waiting.canEdit, isFalse);
      expect(waiting.draft.name, 'Luna');
      expect(openings, 1);
      expect(completed, isEmpty);
      expect(await database.select(database.pets).get(), isEmpty);

      gate.complete(database);
      await saving;
      await form.submit();

      final confirmed = await database.select(database.pets).getSingle();
      expect(confirmed.name, 'Luna');
      expect(completed, [confirmed.id]);
      expect(openings, 1);
      expect(container.read(provider).canLeave, isTrue);
      expect(container.read(provider).hasChanges, isFalse);
    },
  );

  test(
    'cancellation and photo errors preserve the previous selection',
    () async {
      final initial = await saveInitialProfile();
      final provider = petFormControllerProvider(
        PetFormRoute(initial: initial),
      );
      container.listen(provider, (_, _) {});
      final form = container.read(provider.notifier);

      messenger.setMockMethodCallHandler(channel, (_) async => null);
      await form.pickPhoto();
      expect(container.read(provider).photo?.photoJpeg, photo);
      expect(container.read(provider).photoError, isNull);

      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'permissionDenied');
      });
      await form.capturePhoto();
      final failed = container.read(provider);
      expect(failed.operation, PetFormOperation.idle);
      expect(failed.photoError, PetPhotoFailureReason.permissionDenied);
      expect(failed.photo?.photoJpeg, photo);
      expect(failed.hasChanges, isFalse);
    },
  );

  test(
    'a pending photo selection prevents another selection or write',
    () async {
      final provider = petFormControllerProvider(PetFormRoute());
      container.listen(provider, (_, _) {});
      final form = container.read(provider.notifier);
      final selection = Completer<Object?>();
      addTearDown(() {
        if (!selection.isCompleted) selection.complete(null);
      });
      final methods = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) {
        methods.add(call.method);
        return selection.future;
      });
      form.edit(
        (draft) => draft.copyWith(name: 'Luna', species: () => PetSpecies.cat),
      );

      final picking = form.pickPhoto();
      await form.capturePhoto();
      await form.submit();
      expect(
        container.read(provider).operation,
        PetFormOperation.selectingPhoto,
      );
      expect(await database.select(database.pets).get(), isEmpty);
      selection.complete({'photoJpeg': photo, 'thumbnailJpeg': thumbnail});
      await picking;

      expect(methods, ['pick']);
      final selected = container.read(provider);
      expect(selected.hasChanges, isTrue);
      expect(selected.photo?.photoJpeg, photo);
      expect(selected.photo?.thumbnailJpeg, thumbnail);
      form.removePhoto();
      expect(container.read(provider).photo, isNull);
      expect(await database.select(database.pets).get(), isEmpty);
    },
  );

  test(
    'failed edits keep the replacement photo and retry the same draft',
    () async {
      final initial = await saveInitialProfile();
      final provider = petFormControllerProvider(
        PetFormRoute(initial: initial),
      );
      container.listen(provider, (_, _) {});
      final form = container.read(provider.notifier);
      final replacement = Uint8List.fromList([7, 8, 9]);
      final replacementThumbnail = Uint8List.fromList([10]);
      messenger.setMockMethodCallHandler(channel, (_) async {
        return {
          'photoJpeg': replacement,
          'thumbnailJpeg': replacementThumbnail,
        };
      });
      await form.pickPhoto();
      form.edit((draft) => draft.copyWith(name: ' Nora ', breed: 'Siamese'));
      await database.customStatement('''
      CREATE TRIGGER reject_edit BEFORE UPDATE ON pets
      BEGIN SELECT RAISE(ABORT, 'rejected edit'); END
    ''');

      await form.submit();
      final failed = container.read(provider);
      expect(failed.writeResult, isA<PetWriteFailure>());
      expect(failed.canEdit, isTrue);
      expect(failed.hasChanges, isTrue);
      expect(failed.draft.name, ' Nora ');
      expect(failed.draft.breed, 'Siamese');
      expect(failed.photo?.photoJpeg, replacement);
      expect(failed.photo?.thumbnailJpeg, replacementThumbnail);
      final unchanged = await database.select(database.pets).getSingle();
      expect(unchanged.name, 'Luna');
      expect(unchanged.photoJpeg, photo);
      expect(unchanged.thumbnailJpeg, thumbnail);

      await database.customStatement('DROP TRIGGER reject_edit');
      final gate = Completer<AppDatabase>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete(database);
      });
      openDatabase = () => gate.future;
      final retry = form.submit();
      expect(container.read(provider).operation, PetFormOperation.saving);
      expect((await database.select(database.pets).getSingle()).name, 'Luna');
      gate.complete(database);
      await retry;

      final saved = await database.select(database.pets).getSingle();
      expect(saved.id, initial.id);
      expect(saved.name, 'Nora');
      expect(saved.breed, 'Siamese');
      expect(saved.photoJpeg, replacement);
      expect(saved.thumbnailJpeg, replacementThumbnail);
      expect(container.read(provider).writeResult, isA<PetWriteSuccess>());
    },
  );

  test('removing a saved photo only changes storage after submit', () async {
    final initial = await saveInitialProfile();
    final provider = petFormControllerProvider(PetFormRoute(initial: initial));
    container.listen(provider, (_, _) {});
    final form = container.read(provider.notifier);

    form.removePhoto();
    expect(container.read(provider).hasChanges, isTrue);
    expect(container.read(provider).photo, isNull);
    expect((await database.select(database.pets).getSingle()).photoJpeg, photo);

    await form.submit();
    final saved = await database.select(database.pets).getSingle();
    expect(saved.photoJpeg, isNull);
    expect(saved.thumbnailJpeg, isNull);
  });

  test('an observed update refreshes only a pristine route', () async {
    final initial = await saveInitialProfile();
    final dirty = petFormControllerProvider(PetFormRoute(initial: initial));
    container.listen(dirty, (_, _) {});
    container
        .read(dirty.notifier)
        .edit((draft) => draft.copyWith(name: 'Nora'));

    final pristine = petFormControllerProvider(PetFormRoute(initial: initial));
    final refreshed = Completer<void>();
    container.listen(pristine, (_, state) {
      if (state.draft.name == 'Lola' && !refreshed.isCompleted) {
        refreshed.complete();
      }
    });
    expect(
      await repository.update(
        initial.id,
        PetDraft.fromProfile(initial).copyWith(name: 'Lola', breed: 'Siamese'),
      ),
      isA<PetWriteSuccess>(),
    );
    await refreshed.future;
    await container.pump();

    expect(container.read(pristine).draft.breed, 'Siamese');
    expect(container.read(pristine).hasChanges, isFalse);
    expect(container.read(dirty).draft.name, 'Nora');
    expect(container.read(dirty).draft.breed, isEmpty);
    expect(container.read(dirty).hasChanges, isTrue);
  });
}
