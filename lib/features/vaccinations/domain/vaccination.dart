/// A recorded application. Dates use the canonical civil format YYYY-MM-DD.
class Vaccination {
  const Vaccination({
    required this.id,
    required this.petId,
    required this.name,
    required this.appliedOn,
    this.nextDueOn,
    this.notes,
  });

  final int id;
  final int petId;
  final String name;
  final String appliedOn;
  final String? nextDueOn;
  final String? notes;
}

class VaccinationCompletion {
  const VaccinationCompletion({
    required this.petId,
    required this.sourceId,
    required this.actualId,
  });

  final int petId;
  final int sourceId;
  final int actualId;
}

typedef VaccinationOrdinal = ({int position, int total});

class VaccinationSnapshot {
  VaccinationSnapshot({
    required this.petId,
    required Iterable<Vaccination> history,
    required Iterable<VaccinationCompletion> completions,
    required Map<int, VaccinationOrdinal> ordinalById,
    required Iterable<Vaccination> upcoming,
    required this.unreadableCount,
  }) : history = List.unmodifiable(history),
       completions = List.unmodifiable(completions),
       ordinalById = Map.unmodifiable(ordinalById),
       upcoming = List.unmodifiable(upcoming);

  final int petId;
  final List<Vaccination> history;
  final List<VaccinationCompletion> completions;
  final Map<int, VaccinationOrdinal> ordinalById;
  final List<Vaccination> upcoming;
  final int unreadableCount;
}

final _civilDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Checks a stored civil date independently of the clock and the pet's birth.
bool isCanonicalCivilDate(String value) {
  if (value.length != 10) return false;
  final parts = _civilDatePattern.firstMatch(value);
  if (parts == null) return false;

  final year = int.parse(parts[1]!);
  final month = int.parse(parts[2]!);
  final day = int.parse(parts[3]!);
  // Reconstruct in UTC so local time transitions cannot affect the calendar.
  final reconstructed = DateTime.utc(year, month, day);
  return year > 0 &&
      reconstructed.year == year &&
      reconstructed.month == month &&
      reconstructed.day == day;
}
