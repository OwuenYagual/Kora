import 'package:drift/drift.dart';

import '../../../core/storage/app_database.dart';
import '../domain/pet_draft.dart';
import '../domain/pet_profile.dart';
import '../domain/pet_repository.dart';

typedef _PetIdentity = ({
  int id,
  String name,
  PetSpecies species,
  String? otherSpecies,
});
typedef _PetGroup = ({String name, String species});

class DriftPetRepository implements PetRepository {
  const DriftPetRepository(
    this._openDatabase, {
    required int Function(String text) countGraphemes,
    required DateTime Function() localToday,
  }) : _countGraphemes = countGraphemes,
       _localToday = localToday;

  final Future<AppDatabase> Function() _openDatabase;
  final int Function(String text) _countGraphemes;
  final DateTime Function() _localToday;

  @override
  Stream<PetListSnapshot> watchList() async* {
    final db = await _openDatabase();
    yield* db
        .customSelect(
          'SELECT id, name, species, other_species, thumbnail_jpeg FROM pets',
          readsFrom: {db.pets},
        )
        .watch()
        .map(_readList);
  }

  @override
  Stream<PetDetailResult> watchById(int id) async* {
    final db = await _openDatabase();
    yield* db
        .customSelect(
          'SELECT id, name, species, other_species, breed, sex, birth_date, '
          'photo_jpeg, thumbnail_jpeg FROM pets WHERE id = ?',
          variables: [Variable(id)],
          readsFrom: {db.pets},
        )
        .watchSingleOrNull()
        .map(_readDetail);
  }

  @override
  Future<PetWriteResult> create(PetDraft draft) => _write(draft);

  @override
  Future<PetWriteResult> update(int id, PetDraft draft) =>
      _write(draft, id: id);

  Future<PetWriteResult> _write(PetDraft draft, {int? id}) async {
    final validation = draft.validate(
      countGraphemes: _countGraphemes,
      localToday: _localToday(),
    );
    if (validation is InvalidPetDraft) {
      return PetWriteInvalid(validation);
    }
    final values = _writeValues(validation as ValidatedPetDraft);
    try {
      final db = await _openDatabase();
      final savedId = await db.transaction(() async {
        if (id == null) {
          return db.into(db.pets).insert(values);
        }
        final query = db.update(db.pets)..where((table) => table.id.equals(id));
        final changed = await query.write(values);
        if (changed != 1) {
          throw _UnexpectedUpdateCount(changed);
        }
        return id;
      });
      return PetWriteSuccess(savedId);
    } on _UnexpectedUpdateCount catch (error) {
      return PetWriteFailure(
        error.count == 0
            ? PetWriteFailureReason.missing
            : PetWriteFailureReason.storage,
      );
    } catch (_) {
      return const PetWriteFailure(PetWriteFailureReason.storage);
    }
  }

  static PetsCompanion _writeValues(ValidatedPetDraft draft) {
    final (photo, thumbnail) = switch (draft.photoChange) {
      KeepPetPhoto() => (
        const Value<Uint8List?>.absent(),
        const Value<Uint8List?>.absent(),
      ),
      ReplacePetPhoto(:final photo) => (
        Value<Uint8List?>(photo.photoJpeg),
        Value<Uint8List?>(photo.thumbnailJpeg),
      ),
      RemovePetPhoto() => (
        const Value<Uint8List?>(null),
        const Value<Uint8List?>(null),
      ),
    };
    return PetsCompanion(
      name: Value(draft.name),
      species: Value(draft.species.name),
      otherSpecies: Value(draft.otherSpecies),
      breed: Value(draft.breed),
      sex: Value(draft.sex?.name),
      birthDate: Value(draft.birthDate),
      photoJpeg: photo,
      thumbnailJpeg: thumbnail,
    );
  }

  PetListSnapshot _readList(List<QueryRow> rows) {
    final readable = <({PetSummary summary, _PetGroup group})>[];
    final groupSizes = <_PetGroup, int>{};
    for (final row in rows) {
      final summary = _readSummary(row);
      if (summary == null) continue;

      final group = (
        name: _spanishKey(summary.name),
        // Group by the species label shown to the user, including custom labels.
        species: switch (summary.species) {
          PetSpecies.dog => 'perro',
          PetSpecies.cat => 'gato',
          PetSpecies.other => _spanishKey(summary.otherSpecies!),
        },
      );
      readable.add((summary: summary, group: group));
      groupSizes.update(group, (count) => count + 1, ifAbsent: () => 1);
    }
    readable.sort((left, right) {
      final byName = left.group.name.compareTo(right.group.name);
      return byName != 0 ? byName : left.summary.id.compareTo(right.summary.id);
    });

    final positions = <_PetGroup, int>{};
    final entries = <PetListEntry>[];
    for (final (:summary, :group) in readable) {
      final groupSize = groupSizes[group]!;
      final position = positions.update(
        group,
        (index) => index + 1,
        ifAbsent: () => 1,
      );
      entries.add(
        PetListEntry(
          summary: summary,
          ordinal: groupSize > 1 ? position : null,
          groupSize: groupSize,
        ),
      );
    }
    return PetListSnapshot(
      entries: entries,
      unreadableCount: rows.length - readable.length,
    );
  }

  PetSummary? _readSummary(QueryRow row) {
    final identity = _readIdentity(row);
    if (identity == null) return null;

    if (row.data case {'thumbnail_jpeg': final Uint8List? thumbnail}
        when thumbnail?.isEmpty != true) {
      final fields = _validateStoredFields(identity);
      if (fields is ValidatedPetDraft) {
        return PetSummary(
          id: identity.id,
          name: fields.name,
          species: fields.species,
          otherSpecies: fields.otherSpecies,
          thumbnailJpeg: thumbnail,
        );
      }
    }
    return null;
  }

  PetDetailResult _readDetail(QueryRow? row) {
    if (row == null) return const PetDetailMissing();

    final identity = _readIdentity(row);
    if (identity == null) return const PetDetailUnreadable();

    if (row.data case {
      'breed': final String? breed,
      'sex': final String? sexCode,
      'birth_date': final String? birthDate,
      'photo_jpeg': final Uint8List? photo,
      'thumbnail_jpeg': final Uint8List? thumbnail,
    }) {
      final sex = switch (sexCode) {
        'male' => PetSex.male,
        'female' => PetSex.female,
        _ => null,
      };
      if ((sexCode != null && sex == null) ||
          (photo == null) != (thumbnail == null) ||
          photo?.isEmpty == true ||
          thumbnail?.isEmpty == true) {
        return const PetDetailUnreadable();
      }
      final fields = _validateStoredFields(
        identity,
        breed: breed,
        sex: sex,
        birthDate: birthDate,
      );
      if (fields is ValidatedPetDraft) {
        return PetDetailFound(
          PetProfile(
            id: identity.id,
            name: fields.name,
            species: fields.species,
            otherSpecies: fields.otherSpecies,
            breed: fields.breed,
            sex: fields.sex,
            birthDate: fields.birthDate,
            photo: photo == null
                ? null
                : PetPhoto(photoJpeg: photo, thumbnailJpeg: thumbnail!),
          ),
        );
      }
    }
    return const PetDetailUnreadable();
  }

  static _PetIdentity? _readIdentity(QueryRow row) {
    if (row.data
        case {
          'id': final int id,
          'name': final String name,
          'species': final String speciesCode,
          'other_species': final String? otherSpecies,
        }
        when id > 0) {
      final species = switch (speciesCode) {
        'dog' => PetSpecies.dog,
        'cat' => PetSpecies.cat,
        'other' => PetSpecies.other,
        _ => null,
      };
      if (species != null &&
          (species == PetSpecies.other) == (otherSpecies != null)) {
        return (
          id: id,
          name: name,
          species: species,
          otherSpecies: otherSpecies,
        );
      }
    }
    return null;
  }

  // Reading checks calendar dates without applying the write-time clock.
  static final _latestCivilDate = DateTime.utc(9999, 12, 31);

  PetDraftValidation _validateStoredFields(
    _PetIdentity identity, {
    String? breed,
    PetSex? sex,
    String? birthDate,
  }) => PetDraft(
    name: identity.name,
    species: identity.species,
    otherSpecies: identity.otherSpecies ?? '',
    breed: breed ?? '',
    sex: sex,
    birthDate: birthDate ?? '',
  ).validate(countGraphemes: _countGraphemes, localToday: _latestCivilDate);

  static final _accentedVowels = RegExp(r'[áéíóúü]|[aeiou]\u0301|u\u0308');
  static const _plainVowels = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
  };

  // Encode both forms of n so ñ sorts between n and o.
  static String _spanishKey(String text) => text
      .toLowerCase()
      .replaceAll('n\u0303', 'ñ')
      .replaceAllMapped(_accentedVowels, (match) {
        final vowel = match[0]![0];
        return _plainVowels[vowel] ?? vowel;
      })
      .replaceAll('n', 'n0')
      .replaceAll('ñ', 'n1');
}

class _UnexpectedUpdateCount implements Exception {
  const _UnexpectedUpdateCount(this.count);

  final int count;
}
