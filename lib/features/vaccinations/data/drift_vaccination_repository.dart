import 'package:drift/drift.dart';

import '../../../core/storage/app_database.dart' show AppDatabase;
import '../domain/vaccination.dart';
import '../domain/vaccination_repository.dart';
import '../domain/vaccination_rules.dart';

class DriftVaccinationRepository implements VaccinationRepository {
  DriftVaccinationRepository(
    this._open, {
    required int Function(String) countGraphemes,
  }) : _countGraphemes = countGraphemes;

  final Future<AppDatabase> Function() _open;
  final int Function(String) _countGraphemes;

  @override
  Stream<VaccinationSnapshot> watchHistory(int petId) async* {
    final db = await _open();
    final query = db.customSelect(
      '''
      SELECT v.id, v.pet_id, v.name, v.applied_on, v.next_due_on, v.notes,
             outgoing.actual_id, incoming.source_id
      FROM vaccinations AS v
      LEFT JOIN vaccination_completions AS outgoing
        ON outgoing.pet_id = v.pet_id AND outgoing.source_id = v.id
      LEFT JOIN vaccination_completions AS incoming
        ON incoming.pet_id = v.pet_id AND incoming.actual_id = v.id
      WHERE v.pet_id = ?
      ORDER BY v.applied_on DESC, v.id DESC
      ''',
      variables: [Variable.withInt(petId)],
      readsFrom: {db.vaccinations, db.vaccinationCompletions},
    );
    yield* query.watch().map((rows) => _readSnapshot(petId, rows));
  }

  VaccinationSnapshot _readSnapshot(int petId, List<QueryRow> rows) {
    final entries = <int, Vaccination>{};
    final unreadable = <int>{};
    final references = <(int, int)>{};

    for (final row in rows) {
      final data = row.data;
      final id = data['id'];
      if (id is! int) continue;
      final entry = _decodeEntry(petId, data);
      if (entry == null) {
        unreadable.add(id);
      } else {
        entries[id] = entry;
      }

      final source = data['source_id'];
      final actual = data['actual_id'];
      if (source is int) references.add((source, id));
      if (actual is int) references.add((id, actual));
      if ((source != null && source is! int) ||
          (actual != null && actual is! int)) {
        unreadable.add(id);
      }
    }

    final neighbors = <int, Set<int>>{};
    for (final (sourceId, actualId) in references) {
      final source = entries[sourceId];
      final actual = entries[actualId];
      if (source == null ||
          actual == null ||
          !canCompleteVaccination(source, actual)) {
        unreadable.addAll([sourceId, actualId]);
      }
      (neighbors[sourceId] ??= {}).add(actualId);
      (neighbors[actualId] ??= {}).add(sourceId);
    }

    // Quarantine linked rows together so dropping a link to a hidden endpoint
    // cannot expose its forecast as pending or leave an incomplete chain.
    final affected = unreadable.toList();
    for (var index = 0; index < affected.length; index++) {
      for (final related in neighbors[affected[index]] ?? const <int>{}) {
        if (unreadable.add(related)) affected.add(related);
      }
    }
    entries.removeWhere((id, _) => unreadable.contains(id));

    return deriveVaccinationSnapshot(
      petId: petId,
      entries: entries.values,
      completions: [
        for (final (sourceId, actualId) in references)
          if (entries.containsKey(sourceId) && entries.containsKey(actualId))
            VaccinationCompletion(
              petId: petId,
              sourceId: sourceId,
              actualId: actualId,
            ),
      ],
      unreadableCount: rows.length - entries.length,
    );
  }

  Vaccination? _decodeEntry(int petId, Map<String, Object?> data) {
    if (data
        case {
          'id': final int id,
          'pet_id': final int owner,
          'name': final String name,
          'applied_on': final String applied,
          'next_due_on': final String? due,
          'notes': final String? notes,
        }
        when owner == petId &&
            _validText(name, 80) &&
            isCanonicalCivilDate(applied) &&
            (due == null ||
                (isCanonicalCivilDate(due) && due.compareTo(applied) > 0)) &&
            (notes == null || _validText(notes, 500))) {
      return Vaccination(
        id: id,
        petId: owner,
        name: name,
        appliedOn: applied,
        nextDueOn: due,
        notes: notes,
      );
    }
    return null;
  }

  bool _validText(String value, int limit) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty && _countGraphemes(trimmed) <= limit;
  }
}
