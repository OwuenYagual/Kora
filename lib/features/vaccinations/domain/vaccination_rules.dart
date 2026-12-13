import 'vaccination.dart';

String _normalizedName(String name) => name.trim().toLowerCase();

int _historyOrder(Vaccination first, Vaccination second) {
  final byDate = second.appliedOn.compareTo(first.appliedOn);
  return byDate == 0 ? second.id.compareTo(first.id) : byDate;
}

/// Projects the readable entries and verified links for a single pet.
VaccinationSnapshot deriveVaccinationSnapshot({
  required int petId,
  required Iterable<Vaccination> entries,
  Iterable<VaccinationCompletion> completions = const [],
  int unreadableCount = 0,
}) {
  final history = entries.where((entry) => entry.petId == petId).toList()
    ..sort(_historyOrder);
  final links = completions.where((link) => link.petId == petId).toList();
  final completed = links.map((link) => link.sourceId).toSet();
  final upcoming =
      history
          .where(
            (entry) => entry.nextDueOn != null && !completed.contains(entry.id),
          )
          .toList()
        ..sort((first, second) {
          final byDue = first.nextDueOn!.compareTo(second.nextDueOn!);
          return byDue == 0 ? _historyOrder(first, second) : byDue;
        });

  final groups = <(String, String), List<int>>{};
  for (final entry in history) {
    final key = (_normalizedName(entry.name), entry.appliedOn);
    (groups[key] ??= []).add(entry.id);
  }
  final ordinals = <int, VaccinationOrdinal>{};
  for (final group in groups.values.where((group) => group.length > 1)) {
    for (final (index, id) in group.indexed) {
      ordinals[id] = (position: index + 1, total: group.length);
    }
  }

  return VaccinationSnapshot(
    petId: petId,
    history: history,
    completions: links,
    ordinalById: ordinals,
    upcoming: upcoming,
    unreadableCount: unreadableCount,
  );
}

List<Vaccination> vaccinationDuplicates(
  VaccinationSnapshot snapshot, {
  required String name,
  required String appliedOn,
  int? excludingId,
}) {
  final normalized = _normalizedName(name);
  return [
    for (final entry in snapshot.history)
      if (entry.id != excludingId &&
          entry.appliedOn == appliedOn &&
          _normalizedName(entry.name) == normalized)
        entry,
  ];
}

List<Vaccination> vaccinationCompletionCandidates(
  VaccinationSnapshot snapshot, {
  required String name,
  required String appliedOn,
}) {
  final normalized = _normalizedName(name);
  final completed = snapshot.completions.map((link) => link.sourceId).toSet();
  return [
    for (final entry in snapshot.history)
      if (entry.nextDueOn != null &&
          !completed.contains(entry.id) &&
          entry.appliedOn.compareTo(appliedOn) < 0 &&
          _normalizedName(entry.name) == normalized)
        entry,
  ];
}

bool canCompleteVaccination(Vaccination source, Vaccination actual) =>
    source.petId == actual.petId &&
    source.id != actual.id &&
    source.nextDueOn != null &&
    source.appliedOn.compareTo(actual.appliedOn) < 0 &&
    _normalizedName(source.name) == _normalizedName(actual.name);

/// Finds the affected links for an edit, or all links touching a deletion.
List<VaccinationCompletion> vaccinationLinksToRemove(
  VaccinationSnapshot snapshot,
  int id, {
  Vaccination? replacement,
}) {
  final touching = snapshot.completions.where(
    (link) => link.sourceId == id || link.actualId == id,
  );
  if (replacement == null) return touching.toList();

  final byId = {for (final entry in snapshot.history) entry.id: entry};
  if (!byId.containsKey(id) ||
      replacement.id != id ||
      replacement.petId != snapshot.petId) {
    throw ArgumentError.value(
      replacement,
      'replacement',
      'Expected the same application',
    );
  }
  return [
    for (final link in touching)
      if (link.sourceId == id
          ? replacement.nextDueOn != byId[id]!.nextDueOn ||
                !canCompleteVaccination(replacement, byId[link.actualId]!)
          : !canCompleteVaccination(byId[link.sourceId]!, replacement))
        link,
  ];
}
