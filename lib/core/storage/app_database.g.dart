// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class Pets extends Table with TableInfo<Pets, Pet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Pets(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) > 0)',
  );
  static const VerificationMeta _speciesMeta = const VerificationMeta(
    'species',
  );
  late final GeneratedColumn<String> species = GeneratedColumn<String>(
    'species',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (species IN (\'dog\', \'cat\', \'other\'))',
  );
  static const VerificationMeta _otherSpeciesMeta = const VerificationMeta(
    'otherSpecies',
  );
  late final GeneratedColumn<String> otherSpecies = GeneratedColumn<String>(
    'other_species',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _breedMeta = const VerificationMeta('breed');
  late final GeneratedColumn<String> breed = GeneratedColumn<String>(
    'breed',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (sex IS NULL OR sex IN (\'male\', \'female\'))',
  );
  static const VerificationMeta _birthDateMeta = const VerificationMeta(
    'birthDate',
  );
  late final GeneratedColumn<String> birthDate = GeneratedColumn<String>(
    'birth_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (birth_date IS NULL OR birth_date GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\')',
  );
  static const VerificationMeta _photoJpegMeta = const VerificationMeta(
    'photoJpeg',
  );
  late final GeneratedColumn<Uint8List> photoJpeg = GeneratedColumn<Uint8List>(
    'photo_jpeg',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _thumbnailJpegMeta = const VerificationMeta(
    'thumbnailJpeg',
  );
  late final GeneratedColumn<Uint8List> thumbnailJpeg =
      GeneratedColumn<Uint8List>(
        'thumbnail_jpeg',
        aliasedName,
        true,
        type: DriftSqlType.blob,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    species,
    otherSpecies,
    breed,
    sex,
    birthDate,
    photoJpeg,
    thumbnailJpeg,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pets';
  @override
  VerificationContext validateIntegrity(
    Insertable<Pet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('species')) {
      context.handle(
        _speciesMeta,
        species.isAcceptableOrUnknown(data['species']!, _speciesMeta),
      );
    } else if (isInserting) {
      context.missing(_speciesMeta);
    }
    if (data.containsKey('other_species')) {
      context.handle(
        _otherSpeciesMeta,
        otherSpecies.isAcceptableOrUnknown(
          data['other_species']!,
          _otherSpeciesMeta,
        ),
      );
    }
    if (data.containsKey('breed')) {
      context.handle(
        _breedMeta,
        breed.isAcceptableOrUnknown(data['breed']!, _breedMeta),
      );
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    }
    if (data.containsKey('birth_date')) {
      context.handle(
        _birthDateMeta,
        birthDate.isAcceptableOrUnknown(data['birth_date']!, _birthDateMeta),
      );
    }
    if (data.containsKey('photo_jpeg')) {
      context.handle(
        _photoJpegMeta,
        photoJpeg.isAcceptableOrUnknown(data['photo_jpeg']!, _photoJpegMeta),
      );
    }
    if (data.containsKey('thumbnail_jpeg')) {
      context.handle(
        _thumbnailJpegMeta,
        thumbnailJpeg.isAcceptableOrUnknown(
          data['thumbnail_jpeg']!,
          _thumbnailJpegMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Pet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Pet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      species: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species'],
      )!,
      otherSpecies: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}other_species'],
      ),
      breed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}breed'],
      ),
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      ),
      birthDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}birth_date'],
      ),
      photoJpeg: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo_jpeg'],
      ),
      thumbnailJpeg: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}thumbnail_jpeg'],
      ),
    );
  }

  @override
  Pets createAlias(String alias) {
    return Pets(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK((species = \'other\' AND other_species IS NOT NULL AND length(trim(other_species)) > 0)OR(species != \'other\' AND other_species IS NULL))',
    'CHECK((photo_jpeg IS NULL AND thumbnail_jpeg IS NULL)OR(typeof(photo_jpeg) = \'blob\' AND typeof(thumbnail_jpeg) = \'blob\' AND length(photo_jpeg) > 0 AND length(thumbnail_jpeg) > 0))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class Pet extends DataClass implements Insertable<Pet> {
  final int id;
  final String name;
  final String species;
  final String? otherSpecies;
  final String? breed;
  final String? sex;
  final String? birthDate;
  final Uint8List? photoJpeg;
  final Uint8List? thumbnailJpeg;
  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.otherSpecies,
    this.breed,
    this.sex,
    this.birthDate,
    this.photoJpeg,
    this.thumbnailJpeg,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['species'] = Variable<String>(species);
    if (!nullToAbsent || otherSpecies != null) {
      map['other_species'] = Variable<String>(otherSpecies);
    }
    if (!nullToAbsent || breed != null) {
      map['breed'] = Variable<String>(breed);
    }
    if (!nullToAbsent || sex != null) {
      map['sex'] = Variable<String>(sex);
    }
    if (!nullToAbsent || birthDate != null) {
      map['birth_date'] = Variable<String>(birthDate);
    }
    if (!nullToAbsent || photoJpeg != null) {
      map['photo_jpeg'] = Variable<Uint8List>(photoJpeg);
    }
    if (!nullToAbsent || thumbnailJpeg != null) {
      map['thumbnail_jpeg'] = Variable<Uint8List>(thumbnailJpeg);
    }
    return map;
  }

  PetsCompanion toCompanion(bool nullToAbsent) {
    return PetsCompanion(
      id: Value(id),
      name: Value(name),
      species: Value(species),
      otherSpecies: otherSpecies == null && nullToAbsent
          ? const Value.absent()
          : Value(otherSpecies),
      breed: breed == null && nullToAbsent
          ? const Value.absent()
          : Value(breed),
      sex: sex == null && nullToAbsent ? const Value.absent() : Value(sex),
      birthDate: birthDate == null && nullToAbsent
          ? const Value.absent()
          : Value(birthDate),
      photoJpeg: photoJpeg == null && nullToAbsent
          ? const Value.absent()
          : Value(photoJpeg),
      thumbnailJpeg: thumbnailJpeg == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailJpeg),
    );
  }

  factory Pet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Pet(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      species: serializer.fromJson<String>(json['species']),
      otherSpecies: serializer.fromJson<String?>(json['other_species']),
      breed: serializer.fromJson<String?>(json['breed']),
      sex: serializer.fromJson<String?>(json['sex']),
      birthDate: serializer.fromJson<String?>(json['birth_date']),
      photoJpeg: serializer.fromJson<Uint8List?>(json['photo_jpeg']),
      thumbnailJpeg: serializer.fromJson<Uint8List?>(json['thumbnail_jpeg']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'species': serializer.toJson<String>(species),
      'other_species': serializer.toJson<String?>(otherSpecies),
      'breed': serializer.toJson<String?>(breed),
      'sex': serializer.toJson<String?>(sex),
      'birth_date': serializer.toJson<String?>(birthDate),
      'photo_jpeg': serializer.toJson<Uint8List?>(photoJpeg),
      'thumbnail_jpeg': serializer.toJson<Uint8List?>(thumbnailJpeg),
    };
  }

  Pet copyWith({
    int? id,
    String? name,
    String? species,
    Value<String?> otherSpecies = const Value.absent(),
    Value<String?> breed = const Value.absent(),
    Value<String?> sex = const Value.absent(),
    Value<String?> birthDate = const Value.absent(),
    Value<Uint8List?> photoJpeg = const Value.absent(),
    Value<Uint8List?> thumbnailJpeg = const Value.absent(),
  }) => Pet(
    id: id ?? this.id,
    name: name ?? this.name,
    species: species ?? this.species,
    otherSpecies: otherSpecies.present ? otherSpecies.value : this.otherSpecies,
    breed: breed.present ? breed.value : this.breed,
    sex: sex.present ? sex.value : this.sex,
    birthDate: birthDate.present ? birthDate.value : this.birthDate,
    photoJpeg: photoJpeg.present ? photoJpeg.value : this.photoJpeg,
    thumbnailJpeg: thumbnailJpeg.present
        ? thumbnailJpeg.value
        : this.thumbnailJpeg,
  );
  Pet copyWithCompanion(PetsCompanion data) {
    return Pet(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      species: data.species.present ? data.species.value : this.species,
      otherSpecies: data.otherSpecies.present
          ? data.otherSpecies.value
          : this.otherSpecies,
      breed: data.breed.present ? data.breed.value : this.breed,
      sex: data.sex.present ? data.sex.value : this.sex,
      birthDate: data.birthDate.present ? data.birthDate.value : this.birthDate,
      photoJpeg: data.photoJpeg.present ? data.photoJpeg.value : this.photoJpeg,
      thumbnailJpeg: data.thumbnailJpeg.present
          ? data.thumbnailJpeg.value
          : this.thumbnailJpeg,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Pet(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('species: $species, ')
          ..write('otherSpecies: $otherSpecies, ')
          ..write('breed: $breed, ')
          ..write('sex: $sex, ')
          ..write('birthDate: $birthDate, ')
          ..write('photoJpeg: $photoJpeg, ')
          ..write('thumbnailJpeg: $thumbnailJpeg')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    species,
    otherSpecies,
    breed,
    sex,
    birthDate,
    $driftBlobEquality.hash(photoJpeg),
    $driftBlobEquality.hash(thumbnailJpeg),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Pet &&
          other.id == this.id &&
          other.name == this.name &&
          other.species == this.species &&
          other.otherSpecies == this.otherSpecies &&
          other.breed == this.breed &&
          other.sex == this.sex &&
          other.birthDate == this.birthDate &&
          $driftBlobEquality.equals(other.photoJpeg, this.photoJpeg) &&
          $driftBlobEquality.equals(other.thumbnailJpeg, this.thumbnailJpeg));
}

class PetsCompanion extends UpdateCompanion<Pet> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> species;
  final Value<String?> otherSpecies;
  final Value<String?> breed;
  final Value<String?> sex;
  final Value<String?> birthDate;
  final Value<Uint8List?> photoJpeg;
  final Value<Uint8List?> thumbnailJpeg;
  const PetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.species = const Value.absent(),
    this.otherSpecies = const Value.absent(),
    this.breed = const Value.absent(),
    this.sex = const Value.absent(),
    this.birthDate = const Value.absent(),
    this.photoJpeg = const Value.absent(),
    this.thumbnailJpeg = const Value.absent(),
  });
  PetsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String species,
    this.otherSpecies = const Value.absent(),
    this.breed = const Value.absent(),
    this.sex = const Value.absent(),
    this.birthDate = const Value.absent(),
    this.photoJpeg = const Value.absent(),
    this.thumbnailJpeg = const Value.absent(),
  }) : name = Value(name),
       species = Value(species);
  static Insertable<Pet> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? species,
    Expression<String>? otherSpecies,
    Expression<String>? breed,
    Expression<String>? sex,
    Expression<String>? birthDate,
    Expression<Uint8List>? photoJpeg,
    Expression<Uint8List>? thumbnailJpeg,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (species != null) 'species': species,
      if (otherSpecies != null) 'other_species': otherSpecies,
      if (breed != null) 'breed': breed,
      if (sex != null) 'sex': sex,
      if (birthDate != null) 'birth_date': birthDate,
      if (photoJpeg != null) 'photo_jpeg': photoJpeg,
      if (thumbnailJpeg != null) 'thumbnail_jpeg': thumbnailJpeg,
    });
  }

  PetsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? species,
    Value<String?>? otherSpecies,
    Value<String?>? breed,
    Value<String?>? sex,
    Value<String?>? birthDate,
    Value<Uint8List?>? photoJpeg,
    Value<Uint8List?>? thumbnailJpeg,
  }) {
    return PetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      otherSpecies: otherSpecies ?? this.otherSpecies,
      breed: breed ?? this.breed,
      sex: sex ?? this.sex,
      birthDate: birthDate ?? this.birthDate,
      photoJpeg: photoJpeg ?? this.photoJpeg,
      thumbnailJpeg: thumbnailJpeg ?? this.thumbnailJpeg,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (species.present) {
      map['species'] = Variable<String>(species.value);
    }
    if (otherSpecies.present) {
      map['other_species'] = Variable<String>(otherSpecies.value);
    }
    if (breed.present) {
      map['breed'] = Variable<String>(breed.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (birthDate.present) {
      map['birth_date'] = Variable<String>(birthDate.value);
    }
    if (photoJpeg.present) {
      map['photo_jpeg'] = Variable<Uint8List>(photoJpeg.value);
    }
    if (thumbnailJpeg.present) {
      map['thumbnail_jpeg'] = Variable<Uint8List>(thumbnailJpeg.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('species: $species, ')
          ..write('otherSpecies: $otherSpecies, ')
          ..write('breed: $breed, ')
          ..write('sex: $sex, ')
          ..write('birthDate: $birthDate, ')
          ..write('photoJpeg: $photoJpeg, ')
          ..write('thumbnailJpeg: $thumbnailJpeg')
          ..write(')'))
        .toString();
  }
}

class Vaccinations extends Table with TableInfo<Vaccinations, Vaccination> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Vaccinations(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _petIdMeta = const VerificationMeta('petId');
  late final GeneratedColumn<int> petId = GeneratedColumn<int>(
    'pet_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES pets(id)ON UPDATE RESTRICT ON DELETE RESTRICT',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (typeof(name) = \'text\' AND length(trim(name)) > 0)',
  );
  static const VerificationMeta _appliedOnMeta = const VerificationMeta(
    'appliedOn',
  );
  late final GeneratedColumn<String> appliedOn = GeneratedColumn<String>(
    'applied_on',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (typeof(applied_on) = \'text\' AND applied_on GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\')',
  );
  static const VerificationMeta _nextDueOnMeta = const VerificationMeta(
    'nextDueOn',
  );
  late final GeneratedColumn<String> nextDueOn = GeneratedColumn<String>(
    'next_due_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'DEFAULT NULL CHECK (next_due_on IS NULL OR(typeof(next_due_on) = \'text\' AND next_due_on GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\' AND next_due_on > applied_on))',
    defaultValue: const CustomExpression('NULL'),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'DEFAULT NULL CHECK (notes IS NULL OR(typeof(notes) = \'text\' AND length(trim(notes)) > 0))',
    defaultValue: const CustomExpression('NULL'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    petId,
    name,
    appliedOn,
    nextDueOn,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vaccinations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Vaccination> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pet_id')) {
      context.handle(
        _petIdMeta,
        petId.isAcceptableOrUnknown(data['pet_id']!, _petIdMeta),
      );
    } else if (isInserting) {
      context.missing(_petIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('applied_on')) {
      context.handle(
        _appliedOnMeta,
        appliedOn.isAcceptableOrUnknown(data['applied_on']!, _appliedOnMeta),
      );
    } else if (isInserting) {
      context.missing(_appliedOnMeta);
    }
    if (data.containsKey('next_due_on')) {
      context.handle(
        _nextDueOnMeta,
        nextDueOn.isAcceptableOrUnknown(data['next_due_on']!, _nextDueOnMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {petId, id},
  ];
  @override
  Vaccination map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Vaccination(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      petId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pet_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      appliedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}applied_on'],
      )!,
      nextDueOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_due_on'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  Vaccinations createAlias(String alias) {
    return Vaccinations(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(pet_id, id)'];
  @override
  bool get dontWriteConstraints => true;
}

class Vaccination extends DataClass implements Insertable<Vaccination> {
  final int id;
  final int petId;
  final String name;
  final String appliedOn;
  final String? nextDueOn;
  final String? notes;
  const Vaccination({
    required this.id,
    required this.petId,
    required this.name,
    required this.appliedOn,
    this.nextDueOn,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pet_id'] = Variable<int>(petId);
    map['name'] = Variable<String>(name);
    map['applied_on'] = Variable<String>(appliedOn);
    if (!nullToAbsent || nextDueOn != null) {
      map['next_due_on'] = Variable<String>(nextDueOn);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  VaccinationsCompanion toCompanion(bool nullToAbsent) {
    return VaccinationsCompanion(
      id: Value(id),
      petId: Value(petId),
      name: Value(name),
      appliedOn: Value(appliedOn),
      nextDueOn: nextDueOn == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDueOn),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory Vaccination.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Vaccination(
      id: serializer.fromJson<int>(json['id']),
      petId: serializer.fromJson<int>(json['pet_id']),
      name: serializer.fromJson<String>(json['name']),
      appliedOn: serializer.fromJson<String>(json['applied_on']),
      nextDueOn: serializer.fromJson<String?>(json['next_due_on']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pet_id': serializer.toJson<int>(petId),
      'name': serializer.toJson<String>(name),
      'applied_on': serializer.toJson<String>(appliedOn),
      'next_due_on': serializer.toJson<String?>(nextDueOn),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  Vaccination copyWith({
    int? id,
    int? petId,
    String? name,
    String? appliedOn,
    Value<String?> nextDueOn = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => Vaccination(
    id: id ?? this.id,
    petId: petId ?? this.petId,
    name: name ?? this.name,
    appliedOn: appliedOn ?? this.appliedOn,
    nextDueOn: nextDueOn.present ? nextDueOn.value : this.nextDueOn,
    notes: notes.present ? notes.value : this.notes,
  );
  Vaccination copyWithCompanion(VaccinationsCompanion data) {
    return Vaccination(
      id: data.id.present ? data.id.value : this.id,
      petId: data.petId.present ? data.petId.value : this.petId,
      name: data.name.present ? data.name.value : this.name,
      appliedOn: data.appliedOn.present ? data.appliedOn.value : this.appliedOn,
      nextDueOn: data.nextDueOn.present ? data.nextDueOn.value : this.nextDueOn,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Vaccination(')
          ..write('id: $id, ')
          ..write('petId: $petId, ')
          ..write('name: $name, ')
          ..write('appliedOn: $appliedOn, ')
          ..write('nextDueOn: $nextDueOn, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, petId, name, appliedOn, nextDueOn, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Vaccination &&
          other.id == this.id &&
          other.petId == this.petId &&
          other.name == this.name &&
          other.appliedOn == this.appliedOn &&
          other.nextDueOn == this.nextDueOn &&
          other.notes == this.notes);
}

class VaccinationsCompanion extends UpdateCompanion<Vaccination> {
  final Value<int> id;
  final Value<int> petId;
  final Value<String> name;
  final Value<String> appliedOn;
  final Value<String?> nextDueOn;
  final Value<String?> notes;
  const VaccinationsCompanion({
    this.id = const Value.absent(),
    this.petId = const Value.absent(),
    this.name = const Value.absent(),
    this.appliedOn = const Value.absent(),
    this.nextDueOn = const Value.absent(),
    this.notes = const Value.absent(),
  });
  VaccinationsCompanion.insert({
    this.id = const Value.absent(),
    required int petId,
    required String name,
    required String appliedOn,
    this.nextDueOn = const Value.absent(),
    this.notes = const Value.absent(),
  }) : petId = Value(petId),
       name = Value(name),
       appliedOn = Value(appliedOn);
  static Insertable<Vaccination> custom({
    Expression<int>? id,
    Expression<int>? petId,
    Expression<String>? name,
    Expression<String>? appliedOn,
    Expression<String>? nextDueOn,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (petId != null) 'pet_id': petId,
      if (name != null) 'name': name,
      if (appliedOn != null) 'applied_on': appliedOn,
      if (nextDueOn != null) 'next_due_on': nextDueOn,
      if (notes != null) 'notes': notes,
    });
  }

  VaccinationsCompanion copyWith({
    Value<int>? id,
    Value<int>? petId,
    Value<String>? name,
    Value<String>? appliedOn,
    Value<String?>? nextDueOn,
    Value<String?>? notes,
  }) {
    return VaccinationsCompanion(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      name: name ?? this.name,
      appliedOn: appliedOn ?? this.appliedOn,
      nextDueOn: nextDueOn ?? this.nextDueOn,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (petId.present) {
      map['pet_id'] = Variable<int>(petId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (appliedOn.present) {
      map['applied_on'] = Variable<String>(appliedOn.value);
    }
    if (nextDueOn.present) {
      map['next_due_on'] = Variable<String>(nextDueOn.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaccinationsCompanion(')
          ..write('id: $id, ')
          ..write('petId: $petId, ')
          ..write('name: $name, ')
          ..write('appliedOn: $appliedOn, ')
          ..write('nextDueOn: $nextDueOn, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class VaccinationCompletions extends Table
    with TableInfo<VaccinationCompletions, VaccinationCompletion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  VaccinationCompletions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _petIdMeta = const VerificationMeta('petId');
  late final GeneratedColumn<int> petId = GeneratedColumn<int>(
    'pet_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  late final GeneratedColumn<int> sourceId = GeneratedColumn<int>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _actualIdMeta = const VerificationMeta(
    'actualId',
  );
  late final GeneratedColumn<int> actualId = GeneratedColumn<int>(
    'actual_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [petId, sourceId, actualId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vaccination_completions';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaccinationCompletion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pet_id')) {
      context.handle(
        _petIdMeta,
        petId.isAcceptableOrUnknown(data['pet_id']!, _petIdMeta),
      );
    } else if (isInserting) {
      context.missing(_petIdMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('actual_id')) {
      context.handle(
        _actualIdMeta,
        actualId.isAcceptableOrUnknown(data['actual_id']!, _actualIdMeta),
      );
    } else if (isInserting) {
      context.missing(_actualIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {petId, sourceId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {petId, actualId},
  ];
  @override
  VaccinationCompletion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaccinationCompletion(
      petId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pet_id'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_id'],
      )!,
      actualId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_id'],
      )!,
    );
  }

  @override
  VaccinationCompletions createAlias(String alias) {
    return VaccinationCompletions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY(pet_id, source_id)',
    'UNIQUE(pet_id, actual_id)',
    'CHECK(source_id <> actual_id)',
    'FOREIGN KEY(pet_id, source_id)REFERENCES vaccinations(pet_id, id)ON UPDATE RESTRICT ON DELETE RESTRICT',
    'FOREIGN KEY(pet_id, actual_id)REFERENCES vaccinations(pet_id, id)ON UPDATE RESTRICT ON DELETE RESTRICT',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class VaccinationCompletion extends DataClass
    implements Insertable<VaccinationCompletion> {
  final int petId;
  final int sourceId;
  final int actualId;
  const VaccinationCompletion({
    required this.petId,
    required this.sourceId,
    required this.actualId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pet_id'] = Variable<int>(petId);
    map['source_id'] = Variable<int>(sourceId);
    map['actual_id'] = Variable<int>(actualId);
    return map;
  }

  VaccinationCompletionsCompanion toCompanion(bool nullToAbsent) {
    return VaccinationCompletionsCompanion(
      petId: Value(petId),
      sourceId: Value(sourceId),
      actualId: Value(actualId),
    );
  }

  factory VaccinationCompletion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaccinationCompletion(
      petId: serializer.fromJson<int>(json['pet_id']),
      sourceId: serializer.fromJson<int>(json['source_id']),
      actualId: serializer.fromJson<int>(json['actual_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pet_id': serializer.toJson<int>(petId),
      'source_id': serializer.toJson<int>(sourceId),
      'actual_id': serializer.toJson<int>(actualId),
    };
  }

  VaccinationCompletion copyWith({int? petId, int? sourceId, int? actualId}) =>
      VaccinationCompletion(
        petId: petId ?? this.petId,
        sourceId: sourceId ?? this.sourceId,
        actualId: actualId ?? this.actualId,
      );
  VaccinationCompletion copyWithCompanion(
    VaccinationCompletionsCompanion data,
  ) {
    return VaccinationCompletion(
      petId: data.petId.present ? data.petId.value : this.petId,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      actualId: data.actualId.present ? data.actualId.value : this.actualId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaccinationCompletion(')
          ..write('petId: $petId, ')
          ..write('sourceId: $sourceId, ')
          ..write('actualId: $actualId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(petId, sourceId, actualId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaccinationCompletion &&
          other.petId == this.petId &&
          other.sourceId == this.sourceId &&
          other.actualId == this.actualId);
}

class VaccinationCompletionsCompanion
    extends UpdateCompanion<VaccinationCompletion> {
  final Value<int> petId;
  final Value<int> sourceId;
  final Value<int> actualId;
  final Value<int> rowid;
  const VaccinationCompletionsCompanion({
    this.petId = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.actualId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaccinationCompletionsCompanion.insert({
    required int petId,
    required int sourceId,
    required int actualId,
    this.rowid = const Value.absent(),
  }) : petId = Value(petId),
       sourceId = Value(sourceId),
       actualId = Value(actualId);
  static Insertable<VaccinationCompletion> custom({
    Expression<int>? petId,
    Expression<int>? sourceId,
    Expression<int>? actualId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (petId != null) 'pet_id': petId,
      if (sourceId != null) 'source_id': sourceId,
      if (actualId != null) 'actual_id': actualId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaccinationCompletionsCompanion copyWith({
    Value<int>? petId,
    Value<int>? sourceId,
    Value<int>? actualId,
    Value<int>? rowid,
  }) {
    return VaccinationCompletionsCompanion(
      petId: petId ?? this.petId,
      sourceId: sourceId ?? this.sourceId,
      actualId: actualId ?? this.actualId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (petId.present) {
      map['pet_id'] = Variable<int>(petId.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<int>(sourceId.value);
    }
    if (actualId.present) {
      map['actual_id'] = Variable<int>(actualId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaccinationCompletionsCompanion(')
          ..write('petId: $petId, ')
          ..write('sourceId: $sourceId, ')
          ..write('actualId: $actualId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class StorageProbe extends Table
    with TableInfo<StorageProbe, StorageProbeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  StorageProbe(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _probeBitMeta = const VerificationMeta(
    'probeBit',
  );
  late final GeneratedColumn<int> probeBit = GeneratedColumn<int>(
    'probe_bit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (probe_bit IN (0, 1))',
  );
  @override
  List<GeneratedColumn> get $columns => [id, probeBit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'storage_probe';
  @override
  VerificationContext validateIntegrity(
    Insertable<StorageProbeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('probe_bit')) {
      context.handle(
        _probeBitMeta,
        probeBit.isAcceptableOrUnknown(data['probe_bit']!, _probeBitMeta),
      );
    } else if (isInserting) {
      context.missing(_probeBitMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StorageProbeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StorageProbeData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      probeBit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}probe_bit'],
      )!,
    );
  }

  @override
  StorageProbe createAlias(String alias) {
    return StorageProbe(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class StorageProbeData extends DataClass
    implements Insertable<StorageProbeData> {
  final int id;
  final int probeBit;
  const StorageProbeData({required this.id, required this.probeBit});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['probe_bit'] = Variable<int>(probeBit);
    return map;
  }

  StorageProbeCompanion toCompanion(bool nullToAbsent) {
    return StorageProbeCompanion(id: Value(id), probeBit: Value(probeBit));
  }

  factory StorageProbeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StorageProbeData(
      id: serializer.fromJson<int>(json['id']),
      probeBit: serializer.fromJson<int>(json['probe_bit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'probe_bit': serializer.toJson<int>(probeBit),
    };
  }

  StorageProbeData copyWith({int? id, int? probeBit}) =>
      StorageProbeData(id: id ?? this.id, probeBit: probeBit ?? this.probeBit);
  StorageProbeData copyWithCompanion(StorageProbeCompanion data) {
    return StorageProbeData(
      id: data.id.present ? data.id.value : this.id,
      probeBit: data.probeBit.present ? data.probeBit.value : this.probeBit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StorageProbeData(')
          ..write('id: $id, ')
          ..write('probeBit: $probeBit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, probeBit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StorageProbeData &&
          other.id == this.id &&
          other.probeBit == this.probeBit);
}

class StorageProbeCompanion extends UpdateCompanion<StorageProbeData> {
  final Value<int> id;
  final Value<int> probeBit;
  const StorageProbeCompanion({
    this.id = const Value.absent(),
    this.probeBit = const Value.absent(),
  });
  StorageProbeCompanion.insert({
    this.id = const Value.absent(),
    required int probeBit,
  }) : probeBit = Value(probeBit);
  static Insertable<StorageProbeData> custom({
    Expression<int>? id,
    Expression<int>? probeBit,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (probeBit != null) 'probe_bit': probeBit,
    });
  }

  StorageProbeCompanion copyWith({Value<int>? id, Value<int>? probeBit}) {
    return StorageProbeCompanion(
      id: id ?? this.id,
      probeBit: probeBit ?? this.probeBit,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (probeBit.present) {
      map['probe_bit'] = Variable<int>(probeBit.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StorageProbeCompanion(')
          ..write('id: $id, ')
          ..write('probeBit: $probeBit')
          ..write(')'))
        .toString();
  }
}

class AppearancePreference extends Table
    with TableInfo<AppearancePreference, AppearancePreferenceData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AppearancePreference(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtUtcMsMeta = const VerificationMeta(
    'updatedAtUtcMs',
  );
  late final GeneratedColumn<int> updatedAtUtcMs = GeneratedColumn<int>(
    'updated_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, mode, updatedAtUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appearance_preference';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppearancePreferenceData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('updated_at_utc_ms')) {
      context.handle(
        _updatedAtUtcMsMeta,
        updatedAtUtcMs.isAcceptableOrUnknown(
          data['updated_at_utc_ms']!,
          _updatedAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppearancePreferenceData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppearancePreferenceData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      updatedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc_ms'],
      )!,
    );
  }

  @override
  AppearancePreference createAlias(String alias) {
    return AppearancePreference(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AppearancePreferenceData extends DataClass
    implements Insertable<AppearancePreferenceData> {
  final int id;
  final String mode;
  final int updatedAtUtcMs;
  const AppearancePreferenceData({
    required this.id,
    required this.mode,
    required this.updatedAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['mode'] = Variable<String>(mode);
    map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs);
    return map;
  }

  AppearancePreferenceCompanion toCompanion(bool nullToAbsent) {
    return AppearancePreferenceCompanion(
      id: Value(id),
      mode: Value(mode),
      updatedAtUtcMs: Value(updatedAtUtcMs),
    );
  }

  factory AppearancePreferenceData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppearancePreferenceData(
      id: serializer.fromJson<int>(json['id']),
      mode: serializer.fromJson<String>(json['mode']),
      updatedAtUtcMs: serializer.fromJson<int>(json['updated_at_utc_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mode': serializer.toJson<String>(mode),
      'updated_at_utc_ms': serializer.toJson<int>(updatedAtUtcMs),
    };
  }

  AppearancePreferenceData copyWith({
    int? id,
    String? mode,
    int? updatedAtUtcMs,
  }) => AppearancePreferenceData(
    id: id ?? this.id,
    mode: mode ?? this.mode,
    updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
  );
  AppearancePreferenceData copyWithCompanion(
    AppearancePreferenceCompanion data,
  ) {
    return AppearancePreferenceData(
      id: data.id.present ? data.id.value : this.id,
      mode: data.mode.present ? data.mode.value : this.mode,
      updatedAtUtcMs: data.updatedAtUtcMs.present
          ? data.updatedAtUtcMs.value
          : this.updatedAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppearancePreferenceData(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, mode, updatedAtUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppearancePreferenceData &&
          other.id == this.id &&
          other.mode == this.mode &&
          other.updatedAtUtcMs == this.updatedAtUtcMs);
}

class AppearancePreferenceCompanion
    extends UpdateCompanion<AppearancePreferenceData> {
  final Value<int> id;
  final Value<String> mode;
  final Value<int> updatedAtUtcMs;
  const AppearancePreferenceCompanion({
    this.id = const Value.absent(),
    this.mode = const Value.absent(),
    this.updatedAtUtcMs = const Value.absent(),
  });
  AppearancePreferenceCompanion.insert({
    this.id = const Value.absent(),
    required String mode,
    required int updatedAtUtcMs,
  }) : mode = Value(mode),
       updatedAtUtcMs = Value(updatedAtUtcMs);
  static Insertable<AppearancePreferenceData> custom({
    Expression<int>? id,
    Expression<String>? mode,
    Expression<int>? updatedAtUtcMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mode != null) 'mode': mode,
      if (updatedAtUtcMs != null) 'updated_at_utc_ms': updatedAtUtcMs,
    });
  }

  AppearancePreferenceCompanion copyWith({
    Value<int>? id,
    Value<String>? mode,
    Value<int>? updatedAtUtcMs,
  }) {
    return AppearancePreferenceCompanion(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (updatedAtUtcMs.present) {
      map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppearancePreferenceCompanion(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final Pets pets = Pets(this);
  late final Vaccinations vaccinations = Vaccinations(this);
  late final Index idxVaccinationsPetHistory = Index(
    'idx_vaccinations_pet_history',
    'CREATE INDEX idx_vaccinations_pet_history ON vaccinations (pet_id, applied_on DESC, id DESC)',
  );
  late final VaccinationCompletions vaccinationCompletions =
      VaccinationCompletions(this);
  late final StorageProbe storageProbe = StorageProbe(this);
  late final AppearancePreference appearancePreference = AppearancePreference(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    pets,
    vaccinations,
    idxVaccinationsPetHistory,
    vaccinationCompletions,
    storageProbe,
    appearancePreference,
    OnCreateQuery('INSERT INTO storage_probe (id, probe_bit) VALUES (1, 0)'),
  ];
}

typedef $PetsCreateCompanionBuilder = PetsCompanion Function({
  Value<int> id,
  required String name,
  required String species,
  Value<String?> otherSpecies,
  Value<String?> breed,
  Value<String?> sex,
  Value<String?> birthDate,
  Value<Uint8List?> photoJpeg,
  Value<Uint8List?> thumbnailJpeg,
});
typedef $PetsUpdateCompanionBuilder = PetsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> species,
  Value<String?> otherSpecies,
  Value<String?> breed,
  Value<String?> sex,
  Value<String?> birthDate,
  Value<Uint8List?> photoJpeg,
  Value<Uint8List?> thumbnailJpeg,
});

final class $PetsReferences extends BaseReferences<_$AppDatabase, Pets, Pet> {
  $PetsReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<Vaccinations, List<Vaccination>>
  _vaccinationsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.vaccinations,
    aliasName: 'pets__id__vaccinations__pet_id',
  );

  $VaccinationsProcessedTableManager get vaccinationsRefs {
    final manager = $VaccinationsTableManager(
      $_db,
      $_db.vaccinations,
    ).filter((f) => f.petId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_vaccinationsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $PetsFilterComposer extends Composer<_$AppDatabase, Pets> {
  $PetsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get species => $composableBuilder(
    column: $table.species,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otherSpecies => $composableBuilder(
    column: $table.otherSpecies,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get breed => $composableBuilder(
    column: $table.breed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get birthDate => $composableBuilder(
    column: $table.birthDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photoJpeg => $composableBuilder(
    column: $table.photoJpeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get thumbnailJpeg => $composableBuilder(
    column: $table.thumbnailJpeg,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> vaccinationsRefs(
    Expression<bool> Function($VaccinationsFilterComposer f) f,
  ) {
    final $VaccinationsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaccinations,
      getReferencedColumn: (t) => t.petId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $VaccinationsFilterComposer(
            $db: $db,
            $table: $db.vaccinations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $PetsOrderingComposer extends Composer<_$AppDatabase, Pets> {
  $PetsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get species => $composableBuilder(
    column: $table.species,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otherSpecies => $composableBuilder(
    column: $table.otherSpecies,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get breed => $composableBuilder(
    column: $table.breed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get birthDate => $composableBuilder(
    column: $table.birthDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photoJpeg => $composableBuilder(
    column: $table.photoJpeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get thumbnailJpeg => $composableBuilder(
    column: $table.thumbnailJpeg,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PetsAnnotationComposer extends Composer<_$AppDatabase, Pets> {
  $PetsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get species =>
      $composableBuilder(column: $table.species, builder: (column) => column);

  GeneratedColumn<String> get otherSpecies => $composableBuilder(
    column: $table.otherSpecies,
    builder: (column) => column,
  );

  GeneratedColumn<String> get breed =>
      $composableBuilder(column: $table.breed, builder: (column) => column);

  GeneratedColumn<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<String> get birthDate =>
      $composableBuilder(column: $table.birthDate, builder: (column) => column);

  GeneratedColumn<Uint8List> get photoJpeg =>
      $composableBuilder(column: $table.photoJpeg, builder: (column) => column);

  GeneratedColumn<Uint8List> get thumbnailJpeg => $composableBuilder(
    column: $table.thumbnailJpeg,
    builder: (column) => column,
  );

  Expression<T> vaccinationsRefs<T extends Object>(
    Expression<T> Function($VaccinationsAnnotationComposer a) f,
  ) {
    final $VaccinationsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaccinations,
      getReferencedColumn: (t) => t.petId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $VaccinationsAnnotationComposer(
            $db: $db,
            $table: $db.vaccinations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $PetsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Pets,
          Pet,
          $PetsFilterComposer,
          $PetsOrderingComposer,
          $PetsAnnotationComposer,
          $PetsCreateCompanionBuilder,
          $PetsUpdateCompanionBuilder,
          (Pet, $PetsReferences),
          Pet,
          PrefetchHooks Function({bool vaccinationsRefs})
        > {
  $PetsTableManager(_$AppDatabase db, Pets table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PetsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PetsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PetsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> species = const Value.absent(),
                Value<String?> otherSpecies = const Value.absent(),
                Value<String?> breed = const Value.absent(),
                Value<String?> sex = const Value.absent(),
                Value<String?> birthDate = const Value.absent(),
                Value<Uint8List?> photoJpeg = const Value.absent(),
                Value<Uint8List?> thumbnailJpeg = const Value.absent(),
              }) => PetsCompanion(
                id: id,
                name: name,
                species: species,
                otherSpecies: otherSpecies,
                breed: breed,
                sex: sex,
                birthDate: birthDate,
                photoJpeg: photoJpeg,
                thumbnailJpeg: thumbnailJpeg,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String species,
                Value<String?> otherSpecies = const Value.absent(),
                Value<String?> breed = const Value.absent(),
                Value<String?> sex = const Value.absent(),
                Value<String?> birthDate = const Value.absent(),
                Value<Uint8List?> photoJpeg = const Value.absent(),
                Value<Uint8List?> thumbnailJpeg = const Value.absent(),
              }) => PetsCompanion.insert(
                id: id,
                name: name,
                species: species,
                otherSpecies: otherSpecies,
                breed: breed,
                sex: sex,
                birthDate: birthDate,
                photoJpeg: photoJpeg,
                thumbnailJpeg: thumbnailJpeg,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Pets, Pet>(table),
                  $PetsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({vaccinationsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (vaccinationsRefs) db.vaccinations],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (vaccinationsRefs)
                    await $_getPrefetchedDataByColumns<
                      Pet,
                      Pets,
                      Vaccination,
                      Vaccinations
                    >(
                      currentTable: table,
                      referencedTable: $PetsReferences._vaccinationsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $PetsReferences(db, table, p0).vaccinationsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'pet_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $PetsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Pets,
      Pet,
      $PetsFilterComposer,
      $PetsOrderingComposer,
      $PetsAnnotationComposer,
      $PetsCreateCompanionBuilder,
      $PetsUpdateCompanionBuilder,
      (Pet, $PetsReferences),
      Pet,
      PrefetchHooks Function({bool vaccinationsRefs})
    >;
typedef $VaccinationsCreateCompanionBuilder = VaccinationsCompanion Function({
  Value<int> id,
  required int petId,
  required String name,
  required String appliedOn,
  Value<String?> nextDueOn,
  Value<String?> notes,
});
typedef $VaccinationsUpdateCompanionBuilder = VaccinationsCompanion Function({
  Value<int> id,
  Value<int> petId,
  Value<String> name,
  Value<String> appliedOn,
  Value<String?> nextDueOn,
  Value<String?> notes,
});

final class $VaccinationsReferences
    extends BaseReferences<_$AppDatabase, Vaccinations, Vaccination> {
  $VaccinationsReferences(super.$_db, super.$_table, super.$_typedResult);

  static Pets _petIdTable(_$AppDatabase db) =>
      db.pets.createAlias('vaccinations__pet_id__pets__id');

  $PetsProcessedTableManager get petId {
    final $_column = $_itemColumn<int>('pet_id')!;

    final manager = $PetsTableManager(
      $_db,
      $_db.pets,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_petIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $VaccinationsFilterComposer
    extends Composer<_$AppDatabase, Vaccinations> {
  $VaccinationsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appliedOn => $composableBuilder(
    column: $table.appliedOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextDueOn => $composableBuilder(
    column: $table.nextDueOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  $PetsFilterComposer get petId {
    final $PetsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.petId,
      referencedTable: $db.pets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $PetsFilterComposer(
            $db: $db,
            $table: $db.pets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $VaccinationsOrderingComposer
    extends Composer<_$AppDatabase, Vaccinations> {
  $VaccinationsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appliedOn => $composableBuilder(
    column: $table.appliedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextDueOn => $composableBuilder(
    column: $table.nextDueOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  $PetsOrderingComposer get petId {
    final $PetsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.petId,
      referencedTable: $db.pets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $PetsOrderingComposer(
            $db: $db,
            $table: $db.pets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $VaccinationsAnnotationComposer
    extends Composer<_$AppDatabase, Vaccinations> {
  $VaccinationsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get appliedOn =>
      $composableBuilder(column: $table.appliedOn, builder: (column) => column);

  GeneratedColumn<String> get nextDueOn =>
      $composableBuilder(column: $table.nextDueOn, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $PetsAnnotationComposer get petId {
    final $PetsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.petId,
      referencedTable: $db.pets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $PetsAnnotationComposer(
            $db: $db,
            $table: $db.pets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $VaccinationsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Vaccinations,
          Vaccination,
          $VaccinationsFilterComposer,
          $VaccinationsOrderingComposer,
          $VaccinationsAnnotationComposer,
          $VaccinationsCreateCompanionBuilder,
          $VaccinationsUpdateCompanionBuilder,
          (Vaccination, $VaccinationsReferences),
          Vaccination,
          PrefetchHooks Function({bool petId})
        > {
  $VaccinationsTableManager(_$AppDatabase db, Vaccinations table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $VaccinationsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $VaccinationsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $VaccinationsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> petId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> appliedOn = const Value.absent(),
                Value<String?> nextDueOn = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => VaccinationsCompanion(
                id: id,
                petId: petId,
                name: name,
                appliedOn: appliedOn,
                nextDueOn: nextDueOn,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int petId,
                required String name,
                required String appliedOn,
                Value<String?> nextDueOn = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => VaccinationsCompanion.insert(
                id: id,
                petId: petId,
                name: name,
                appliedOn: appliedOn,
                nextDueOn: nextDueOn,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Vaccinations, Vaccination>(table),
                  $VaccinationsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({petId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (petId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.petId,
                        referencedTable: $VaccinationsReferences._petIdTable(
                          db,
                        ),
                        referencedColumn: $VaccinationsReferences
                            ._petIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $VaccinationsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Vaccinations,
      Vaccination,
      $VaccinationsFilterComposer,
      $VaccinationsOrderingComposer,
      $VaccinationsAnnotationComposer,
      $VaccinationsCreateCompanionBuilder,
      $VaccinationsUpdateCompanionBuilder,
      (Vaccination, $VaccinationsReferences),
      Vaccination,
      PrefetchHooks Function({bool petId})
    >;
typedef $VaccinationCompletionsCreateCompanionBuilder =
    VaccinationCompletionsCompanion Function({
      required int petId,
      required int sourceId,
      required int actualId,
      Value<int> rowid,
    });
typedef $VaccinationCompletionsUpdateCompanionBuilder =
    VaccinationCompletionsCompanion Function({
      Value<int> petId,
      Value<int> sourceId,
      Value<int> actualId,
      Value<int> rowid,
    });

class $VaccinationCompletionsFilterComposer
    extends Composer<_$AppDatabase, VaccinationCompletions> {
  $VaccinationCompletionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get petId => $composableBuilder(
    column: $table.petId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualId => $composableBuilder(
    column: $table.actualId,
    builder: (column) => ColumnFilters(column),
  );
}

class $VaccinationCompletionsOrderingComposer
    extends Composer<_$AppDatabase, VaccinationCompletions> {
  $VaccinationCompletionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get petId => $composableBuilder(
    column: $table.petId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualId => $composableBuilder(
    column: $table.actualId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $VaccinationCompletionsAnnotationComposer
    extends Composer<_$AppDatabase, VaccinationCompletions> {
  $VaccinationCompletionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get petId =>
      $composableBuilder(column: $table.petId, builder: (column) => column);

  GeneratedColumn<int> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<int> get actualId =>
      $composableBuilder(column: $table.actualId, builder: (column) => column);
}

class $VaccinationCompletionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          VaccinationCompletions,
          VaccinationCompletion,
          $VaccinationCompletionsFilterComposer,
          $VaccinationCompletionsOrderingComposer,
          $VaccinationCompletionsAnnotationComposer,
          $VaccinationCompletionsCreateCompanionBuilder,
          $VaccinationCompletionsUpdateCompanionBuilder,
          (
            VaccinationCompletion,
            BaseReferences<
              _$AppDatabase,
              VaccinationCompletions,
              VaccinationCompletion
            >,
          ),
          VaccinationCompletion,
          PrefetchHooks Function()
        > {
  $VaccinationCompletionsTableManager(
    _$AppDatabase db,
    VaccinationCompletions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $VaccinationCompletionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $VaccinationCompletionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $VaccinationCompletionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> petId = const Value.absent(),
                Value<int> sourceId = const Value.absent(),
                Value<int> actualId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaccinationCompletionsCompanion(
                petId: petId,
                sourceId: sourceId,
                actualId: actualId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int petId,
                required int sourceId,
                required int actualId,
                Value<int> rowid = const Value.absent(),
              }) => VaccinationCompletionsCompanion.insert(
                petId: petId,
                sourceId: sourceId,
                actualId: actualId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<VaccinationCompletions, VaccinationCompletion>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    VaccinationCompletions,
                    VaccinationCompletion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $VaccinationCompletionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      VaccinationCompletions,
      VaccinationCompletion,
      $VaccinationCompletionsFilterComposer,
      $VaccinationCompletionsOrderingComposer,
      $VaccinationCompletionsAnnotationComposer,
      $VaccinationCompletionsCreateCompanionBuilder,
      $VaccinationCompletionsUpdateCompanionBuilder,
      (
        VaccinationCompletion,
        BaseReferences<
          _$AppDatabase,
          VaccinationCompletions,
          VaccinationCompletion
        >,
      ),
      VaccinationCompletion,
      PrefetchHooks Function()
    >;
typedef $StorageProbeCreateCompanionBuilder = StorageProbeCompanion Function({
  Value<int> id,
  required int probeBit,
});
typedef $StorageProbeUpdateCompanionBuilder = StorageProbeCompanion Function({
  Value<int> id,
  Value<int> probeBit,
});

class $StorageProbeFilterComposer
    extends Composer<_$AppDatabase, StorageProbe> {
  $StorageProbeFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get probeBit => $composableBuilder(
    column: $table.probeBit,
    builder: (column) => ColumnFilters(column),
  );
}

class $StorageProbeOrderingComposer
    extends Composer<_$AppDatabase, StorageProbe> {
  $StorageProbeOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get probeBit => $composableBuilder(
    column: $table.probeBit,
    builder: (column) => ColumnOrderings(column),
  );
}

class $StorageProbeAnnotationComposer
    extends Composer<_$AppDatabase, StorageProbe> {
  $StorageProbeAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get probeBit =>
      $composableBuilder(column: $table.probeBit, builder: (column) => column);
}

class $StorageProbeTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          StorageProbe,
          StorageProbeData,
          $StorageProbeFilterComposer,
          $StorageProbeOrderingComposer,
          $StorageProbeAnnotationComposer,
          $StorageProbeCreateCompanionBuilder,
          $StorageProbeUpdateCompanionBuilder,
          (
            StorageProbeData,
            BaseReferences<_$AppDatabase, StorageProbe, StorageProbeData>,
          ),
          StorageProbeData,
          PrefetchHooks Function()
        > {
  $StorageProbeTableManager(_$AppDatabase db, StorageProbe table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $StorageProbeFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $StorageProbeOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $StorageProbeAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> probeBit = const Value.absent(),
          }) => StorageProbeCompanion(id: id, probeBit: probeBit),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int probeBit,
          }) => StorageProbeCompanion.insert(id: id, probeBit: probeBit),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<StorageProbe, StorageProbeData>(table),
                  BaseReferences<_$AppDatabase, StorageProbe, StorageProbeData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $StorageProbeProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      StorageProbe,
      StorageProbeData,
      $StorageProbeFilterComposer,
      $StorageProbeOrderingComposer,
      $StorageProbeAnnotationComposer,
      $StorageProbeCreateCompanionBuilder,
      $StorageProbeUpdateCompanionBuilder,
      (
        StorageProbeData,
        BaseReferences<_$AppDatabase, StorageProbe, StorageProbeData>,
      ),
      StorageProbeData,
      PrefetchHooks Function()
    >;
typedef $AppearancePreferenceCreateCompanionBuilder =
    AppearancePreferenceCompanion Function({
      Value<int> id,
      required String mode,
      required int updatedAtUtcMs,
    });
typedef $AppearancePreferenceUpdateCompanionBuilder =
    AppearancePreferenceCompanion Function({
      Value<int> id,
      Value<String> mode,
      Value<int> updatedAtUtcMs,
    });

class $AppearancePreferenceFilterComposer
    extends Composer<_$AppDatabase, AppearancePreference> {
  $AppearancePreferenceFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $AppearancePreferenceOrderingComposer
    extends Composer<_$AppDatabase, AppearancePreference> {
  $AppearancePreferenceOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AppearancePreferenceAnnotationComposer
    extends Composer<_$AppDatabase, AppearancePreference> {
  $AppearancePreferenceAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => column,
  );
}

class $AppearancePreferenceTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AppearancePreference,
          AppearancePreferenceData,
          $AppearancePreferenceFilterComposer,
          $AppearancePreferenceOrderingComposer,
          $AppearancePreferenceAnnotationComposer,
          $AppearancePreferenceCreateCompanionBuilder,
          $AppearancePreferenceUpdateCompanionBuilder,
          (
            AppearancePreferenceData,
            BaseReferences<
              _$AppDatabase,
              AppearancePreference,
              AppearancePreferenceData
            >,
          ),
          AppearancePreferenceData,
          PrefetchHooks Function()
        > {
  $AppearancePreferenceTableManager(
    _$AppDatabase db,
    AppearancePreference table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AppearancePreferenceFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AppearancePreferenceOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AppearancePreferenceAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int> updatedAtUtcMs = const Value.absent(),
              }) => AppearancePreferenceCompanion(
                id: id,
                mode: mode,
                updatedAtUtcMs: updatedAtUtcMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mode,
                required int updatedAtUtcMs,
              }) => AppearancePreferenceCompanion.insert(
                id: id,
                mode: mode,
                updatedAtUtcMs: updatedAtUtcMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AppearancePreference, AppearancePreferenceData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    AppearancePreference,
                    AppearancePreferenceData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AppearancePreferenceProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AppearancePreference,
      AppearancePreferenceData,
      $AppearancePreferenceFilterComposer,
      $AppearancePreferenceOrderingComposer,
      $AppearancePreferenceAnnotationComposer,
      $AppearancePreferenceCreateCompanionBuilder,
      $AppearancePreferenceUpdateCompanionBuilder,
      (
        AppearancePreferenceData,
        BaseReferences<
          _$AppDatabase,
          AppearancePreference,
          AppearancePreferenceData
        >,
      ),
      AppearancePreferenceData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $PetsTableManager get pets => $PetsTableManager(_db, _db.pets);
  $VaccinationsTableManager get vaccinations =>
      $VaccinationsTableManager(_db, _db.vaccinations);
  $VaccinationCompletionsTableManager get vaccinationCompletions =>
      $VaccinationCompletionsTableManager(_db, _db.vaccinationCompletions);
  $StorageProbeTableManager get storageProbe =>
      $StorageProbeTableManager(_db, _db.storageProbe);
  $AppearancePreferenceTableManager get appearancePreference =>
      $AppearancePreferenceTableManager(_db, _db.appearancePreference);
}
