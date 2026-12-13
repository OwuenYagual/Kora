import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/features/pets/domain/pet_draft.dart';
import 'package:kora/features/pets/domain/pet_profile.dart';

void main() {
  final defaultToday = DateTime(2024, 3, 1);

  PetDraftValidation validate(PetDraft draft, {DateTime? today}) =>
      draft.validate(
        countGraphemes: (text) => text.characters.length,
        localToday: today ?? defaultToday,
      );

  test('accepts a minimal profile and trims its name', () {
    const draft = PetDraft(name: '  Luna  ', species: PetSpecies.cat);
    final valid = validate(draft) as ValidatedPetDraft;

    expect(valid.name, 'Luna');
    expect(valid.species, PetSpecies.cat);
    expect(valid.otherSpecies, isNull);
    expect(valid.breed, isNull);
    expect(valid.sex, isNull);
    expect(valid.birthDate, isNull);
    expect(valid.photoChange, isA<KeepPetPhoto>());
    expect(draft.name, '  Luna  ');
  });

  test('identifies missing required fields and keeps the input', () {
    const draft = PetDraft(name: ' \t ');
    final invalid = validate(draft) as InvalidPetDraft;

    expect(invalid.errors, {
      PetDraftField.name: PetDraftError.missing,
      PetDraftField.species: PetDraftError.missing,
    });
    expect(invalid.draft, same(draft));
  });

  test('accepts 80 compound emoji graphemes after trimming', () {
    final text = '👩🏽‍⚕️' * 80;
    final valid = validate(
      PetDraft(
        name: ' $text ',
        species: PetSpecies.other,
        otherSpecies: '\t$text ',
        breed: ' $text\n',
      ),
    ) as ValidatedPetDraft;

    expect(valid.name, text);
    expect(valid.otherSpecies, text);
    expect(valid.breed, text);
  });

  test('reports all fields with 81 graphemes without truncating them', () {
    final text = '👩🏽‍⚕️' * 81;
    final draft = PetDraft(
      name: ' $text ',
      species: PetSpecies.other,
      otherSpecies: '\t$text ',
      breed: ' $text\n',
    );
    final invalid = validate(draft) as InvalidPetDraft;

    expect(invalid.errors, {
      PetDraftField.name: PetDraftError.tooLong,
      PetDraftField.otherSpecies: PetDraftError.tooLong,
      PetDraftField.breed: PetDraftError.tooLong,
    });
    expect(invalid.draft, same(draft));
    expect(invalid.draft.name, ' $text ');
    expect(invalid.draft.otherSpecies, '\t$text ');
    expect(invalid.draft.breed, ' $text\n');
  });

  test('requires a custom species only when Other is selected', () {
    const draft = PetDraft(
      name: 'Nora',
      species: PetSpecies.other,
      otherSpecies: '   ',
    );
    final invalid = validate(draft) as InvalidPetDraft;

    expect(invalid.errors, {PetDraftField.otherSpecies: PetDraftError.missing});
    expect(invalid.draft.otherSpecies, '   ');

    final edited = draft.copyWith(otherSpecies: '  Rabbit ');
    final other = validate(edited) as ValidatedPetDraft;
    expect(other.otherSpecies, 'Rabbit');

    final dog = validate(
      edited.copyWith(species: () => PetSpecies.dog),
    ) as ValidatedPetDraft;
    expect(dog.otherSpecies, isNull);
  });

  test('can clear breed, sex and birth date without changing the profile', () {
    const initial = PetProfile(
      id: 1,
      name: 'Luna',
      species: PetSpecies.cat,
      breed: 'Siamese',
      sex: PetSex.female,
      birthDate: '2020-02-29',
    );
    final original = PetDraft.fromProfile(initial);
    final draft = original.copyWith(
      breed: '  ',
      sex: () => null,
      birthDate: '',
    );
    final valid = validate(draft) as ValidatedPetDraft;

    expect(original.hasChanges, isFalse);
    expect(draft.hasChanges, isTrue);
    expect(draft.initial, same(initial));
    expect(valid.breed, isNull);
    expect(valid.sex, isNull);
    expect(valid.birthDate, isNull);
    expect(initial.breed, 'Siamese');
    expect(initial.sex, PetSex.female);
    expect(initial.birthDate, '2020-02-29');
  });

  test('only accepts existing dates written as YYYY-MM-DD', () {
    const draft = PetDraft(name: 'Luna', species: PetSpecies.cat);

    for (final date in ['2023-02-29', '2024-04-31', '2024-00-02', '2024-2-9']) {
      final invalid =
          validate(draft.copyWith(birthDate: date)) as InvalidPetDraft;
      expect(invalid.errors, {
        PetDraftField.birthDate: PetDraftError.invalidDate,
      });
      expect(invalid.draft.birthDate, date);
    }
    final leapDay =
        validate(draft.copyWith(birthDate: '2024-02-29')) as ValidatedPetDraft;
    expect(leapDay.birthDate, '2024-02-29');
  });

  test('uses the supplied local civil day to reject future dates', () {
    const draft = PetDraft(
      name: 'Luna',
      species: PetSpecies.cat,
      birthDate: '2024-03-01',
    );
    final beforeMidnight = validate(
      draft,
      today: DateTime(2024, 2, 29, 23, 59),
    ) as InvalidPetDraft;
    expect(beforeMidnight.errors, {
      PetDraftField.birthDate: PetDraftError.futureDate,
    });
    expect(beforeMidnight.draft.birthDate, '2024-03-01');

    final atMidnight =
        validate(draft, today: DateTime(2024, 3, 1)) as ValidatedPetDraft;
    expect(atMidnight.birthDate, '2024-03-01');
  });

  test('tracks pending photo and field changes relative to the profile', () {
    final originalPhoto = PetPhoto(
      photoJpeg: Uint8List.fromList([1, 2]),
      thumbnailJpeg: Uint8List.fromList([1]),
    );
    final replacement = PetPhoto(
      photoJpeg: Uint8List.fromList([3, 4]),
      thumbnailJpeg: Uint8List.fromList([3]),
    );
    final initial = PetProfile(
      id: 1,
      name: 'Nora',
      species: PetSpecies.other,
      otherSpecies: 'Rabbit',
      photo: originalPhoto,
    );
    final draft = PetDraft.fromProfile(initial);
    final renamed = draft.copyWith(name: 'Nora II');
    final replacing = draft.copyWith(photoChange: ReplacePetPhoto(replacement));
    final removing = draft.copyWith(photoChange: const RemovePetPhoto());

    expect(draft.hasChanges, isFalse);
    expect(renamed.hasChanges, isTrue);
    expect(renamed.copyWith(name: 'Nora').hasChanges, isFalse);
    expect(replacing.hasChanges, isTrue);
    expect(removing.hasChanges, isTrue);
    expect(
      replacing.copyWith(photoChange: const KeepPetPhoto()).hasChanges,
      isFalse,
    );
    final validReplacement = validate(replacing) as ValidatedPetDraft;
    expect(
      (validReplacement.photoChange as ReplacePetPhoto).photo,
      replacement,
    );
    expect(
      (validate(removing) as ValidatedPetDraft).photoChange,
      isA<RemovePetPhoto>(),
    );
    expect(initial.photo, same(originalPhoto));
    expect(initial.summary.id, 1);
    expect(initial.summary.name, 'Nora');
    expect(initial.summary.species, PetSpecies.other);
    expect(initial.summary.otherSpecies, 'Rabbit');
    expect(initial.summary.thumbnailJpeg, [1]);
  });

  test('removing an unconfirmed photo restores a new draft to pristine', () {
    final photo = PetPhoto(
      photoJpeg: Uint8List.fromList([1, 2]),
      thumbnailJpeg: Uint8List.fromList([1]),
    );
    const draft = PetDraft();
    final selected = draft.copyWith(photoChange: ReplacePetPhoto(photo));

    expect(draft.hasChanges, isFalse);
    expect(selected.hasChanges, isTrue);
    expect(
      selected.copyWith(photoChange: const RemovePetPhoto()).hasChanges,
      isFalse,
    );
  });
}
