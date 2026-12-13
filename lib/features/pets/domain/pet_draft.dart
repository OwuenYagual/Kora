import 'pet_profile.dart';

enum PetDraftField { name, species, otherSpecies, breed, birthDate }

enum PetDraftError { missing, tooLong, invalidDate, futureDate }

sealed class PetPhotoChange {
  const PetPhotoChange();
}

class KeepPetPhoto extends PetPhotoChange {
  const KeepPetPhoto();
}

class ReplacePetPhoto extends PetPhotoChange {
  const ReplacePetPhoto(this.photo);

  final PetPhoto photo;
}

class RemovePetPhoto extends PetPhotoChange {
  const RemovePetPhoto();
}

class PetDraft {
  const PetDraft({
    this.name = '',
    this.species,
    this.otherSpecies = '',
    this.breed = '',
    this.sex,
    this.birthDate = '',
    this.photoChange = const KeepPetPhoto(),
  }) : initial = null;

  const PetDraft._({
    required this.initial,
    required this.name,
    required this.species,
    required this.otherSpecies,
    required this.breed,
    required this.sex,
    required this.birthDate,
    required this.photoChange,
  });

  factory PetDraft.fromProfile(PetProfile profile) => PetDraft._(
    initial: profile,
    name: profile.name,
    species: profile.species,
    otherSpecies: profile.otherSpecies ?? '',
    breed: profile.breed ?? '',
    sex: profile.sex,
    birthDate: profile.birthDate ?? '',
    photoChange: const KeepPetPhoto(),
  );

  static const _maxTextGraphemes = 80;
  static final _civilDatePattern = RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$');

  final PetProfile? initial;
  final String name;
  final PetSpecies? species;
  final String otherSpecies;
  final String breed;
  final PetSex? sex;
  final String birthDate;
  final PetPhotoChange photoChange;

  /// A callback returning null clears an optional selection.
  PetDraft copyWith({
    String? name,
    PetSpecies? Function()? species,
    String? otherSpecies,
    String? breed,
    PetSex? Function()? sex,
    String? birthDate,
    PetPhotoChange? photoChange,
  }) => PetDraft._(
    initial: initial,
    name: name ?? this.name,
    species: species == null ? this.species : species(),
    otherSpecies: otherSpecies ?? this.otherSpecies,
    breed: breed ?? this.breed,
    sex: sex == null ? this.sex : sex(),
    birthDate: birthDate ?? this.birthDate,
    photoChange: photoChange ?? this.photoChange,
  );

  bool get hasChanges {
    final photoChanged = switch (photoChange) {
      KeepPetPhoto() => false,
      ReplacePetPhoto() => true,
      RemovePetPhoto() => initial?.photo != null,
    };
    return photoChanged ||
        name != (initial?.name ?? '') ||
        species != initial?.species ||
        (species == PetSpecies.other &&
            otherSpecies != (initial?.otherSpecies ?? '')) ||
        breed != (initial?.breed ?? '') ||
        sex != initial?.sex ||
        birthDate != (initial?.birthDate ?? '');
  }

  PetDraftValidation validate({
    required int Function(String text) countGraphemes,
    required DateTime localToday,
  }) {
    final name = this.name.trim();
    final species = this.species;
    final otherSpecies = species == PetSpecies.other
        ? this.otherSpecies.trim()
        : null;
    final breed = this.breed.trim();
    final birthDate = this.birthDate.trim();
    final errors = <PetDraftField, PetDraftError>{};

    void checkText(
      PetDraftField field,
      String value, {
      bool mandatory = false,
    }) {
      if (value.isEmpty && mandatory) {
        errors[field] = PetDraftError.missing;
      } else if (value.isNotEmpty &&
          countGraphemes(value) > _maxTextGraphemes) {
        errors[field] = PetDraftError.tooLong;
      }
    }

    checkText(PetDraftField.name, name, mandatory: true);
    if (species == null) {
      errors[PetDraftField.species] = PetDraftError.missing;
    }
    if (otherSpecies != null) {
      checkText(PetDraftField.otherSpecies, otherSpecies, mandatory: true);
    }
    checkText(PetDraftField.breed, breed);
    if (birthDate.isNotEmpty) {
      final dateError = _checkBirthDate(birthDate, localToday);
      if (dateError != null) {
        errors[PetDraftField.birthDate] = dateError;
      }
    }

    if (species == null || errors.isNotEmpty) {
      return InvalidPetDraft._(this, Map.unmodifiable(errors));
    }
    return ValidatedPetDraft._(
      name: name,
      species: species,
      otherSpecies: otherSpecies,
      breed: breed.isEmpty ? null : breed,
      sex: sex,
      birthDate: birthDate.isEmpty ? null : birthDate,
      photoChange: photoChange,
    );
  }

  static PetDraftError? _checkBirthDate(String value, DateTime localToday) {
    if (!_civilDatePattern.hasMatch(value)) {
      return PetDraftError.invalidDate;
    }
    final year = int.parse(value.substring(0, 4));
    final month = int.parse(value.substring(5, 7));
    final day = int.parse(value.substring(8, 10));
    final date = DateTime.utc(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return PetDraftError.invalidDate;
    }
    // Compare civil components without adjusting them for a time zone.
    final today = DateTime.utc(
      localToday.year,
      localToday.month,
      localToday.day,
    );
    return date.isAfter(today) ? PetDraftError.futureDate : null;
  }
}

sealed class PetDraftValidation {
  const PetDraftValidation();
}

class InvalidPetDraft extends PetDraftValidation {
  const InvalidPetDraft._(this.draft, this.errors);

  final PetDraft draft;
  final Map<PetDraftField, PetDraftError> errors;
}

class ValidatedPetDraft extends PetDraftValidation {
  const ValidatedPetDraft._({
    required this.name,
    required this.species,
    required this.otherSpecies,
    required this.breed,
    required this.sex,
    required this.birthDate,
    required this.photoChange,
  });

  final String name;
  final PetSpecies species;
  final String? otherSpecies;
  final String? breed;
  final PetSex? sex;
  final String? birthDate;
  final PetPhotoChange photoChange;
}
