import 'dart:typed_data';

enum PetSpecies { dog, cat, other }

enum PetSex { male, female }

class PetPhoto {
  PetPhoto({required Uint8List photoJpeg, required Uint8List thumbnailJpeg})
    : photoJpeg = Uint8List.fromList(photoJpeg).asUnmodifiableView(),
      thumbnailJpeg = Uint8List.fromList(thumbnailJpeg).asUnmodifiableView();

  final Uint8List photoJpeg;
  final Uint8List thumbnailJpeg;
}

class PetProfile {
  const PetProfile({
    required this.id,
    required this.name,
    required this.species,
    this.otherSpecies,
    this.breed,
    this.sex,
    this.birthDate,
    this.photo,
  });

  final int id;
  final String name;
  final PetSpecies species;
  final String? otherSpecies;
  final String? breed;
  final PetSex? sex;

  /// A civil date in YYYY-MM-DD form.
  final String? birthDate;
  final PetPhoto? photo;

  PetSummary get summary => PetSummary(
    id: id,
    name: name,
    species: species,
    otherSpecies: otherSpecies,
    thumbnailJpeg: photo?.thumbnailJpeg,
  );
}

class PetSummary {
  PetSummary({
    required this.id,
    required this.name,
    required this.species,
    this.otherSpecies,
    Uint8List? thumbnailJpeg,
  }) : thumbnailJpeg = thumbnailJpeg == null
           ? null
           : Uint8List.fromList(thumbnailJpeg).asUnmodifiableView();

  final int id;
  final String name;
  final PetSpecies species;
  final String? otherSpecies;
  final Uint8List? thumbnailJpeg;
}
