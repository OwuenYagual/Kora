import 'vaccination.dart';
import 'vaccination_draft.dart';

abstract interface class VaccinationRepository {
  /// Emits readable history and its unreadable row count. Query failures are
  /// stream errors, distinct from a snapshot with no readable rows.
  Stream<VaccinationSnapshot> watchHistory(int petId);

  Future<VaccinationWriteResult> create(
    int petId,
    VaccinationDraft draft, [
    VaccinationDecisions decisions = const VaccinationDecisions(),
  ]);
}

sealed class VaccinationWriteResult {
  const VaccinationWriteResult();
}

final class VaccinationSaved extends VaccinationWriteResult {
  const VaccinationSaved(this.id);

  final int id;
}

final class VaccinationInvalid extends VaccinationWriteResult {
  const VaccinationInvalid(this.errors);

  final VaccinationDraftErrors errors;
}

final class VaccinationConflict extends VaccinationWriteResult {
  const VaccinationConflict();
}

final class VaccinationMissing extends VaccinationWriteResult {
  const VaccinationMissing();
}

final class VaccinationReadBlocked extends VaccinationWriteResult {
  const VaccinationReadBlocked();
}

final class VaccinationStorageFailure extends VaccinationWriteResult {
  const VaccinationStorageFailure(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

typedef VaccinationAttempt = ({
  int petId,
  int? id,
  (String, String, String, String)? draft,
});

sealed class VaccinationQuestion extends VaccinationWriteResult {
  const VaccinationQuestion();
}

sealed class VaccinationEntriesQuestion extends VaccinationQuestion {
  VaccinationEntriesQuestion(
    this.attempt,
    VaccinationSnapshot snapshot,
    Iterable<Vaccination> entries,
  ) : entries = List.unmodifiable(entries),
      ordinalById = Map.unmodifiable(snapshot.ordinalById),
      unreadableCount = snapshot.unreadableCount;

  final VaccinationAttempt attempt;
  final List<Vaccination> entries;
  final Map<int, VaccinationOrdinal> ordinalById;
  final int unreadableCount;

  bool _matches(VaccinationEntriesQuestion other) {
    if (attempt != other.attempt ||
        unreadableCount != other.unreadableCount ||
        entries.length != other.entries.length) {
      return false;
    }
    for (final (index, entry) in entries.indexed) {
      if (_version(entry) != _version(other.entries[index]) ||
          ordinalById[entry.id] != other.ordinalById[entry.id]) {
        return false;
      }
    }
    return true;
  }
}

final class VaccinationDuplicateQuestion extends VaccinationEntriesQuestion {
  VaccinationDuplicateQuestion(super.attempt, super.snapshot, super.entries);

  VaccinationDecisions approve() => VaccinationDecisions._(duplicate: this);
}

final class VaccinationForecastQuestion extends VaccinationEntriesQuestion {
  VaccinationForecastQuestion(
    super.attempt,
    super.snapshot,
    super.entries,
    this._duplicate,
  );

  final VaccinationDuplicateQuestion? _duplicate;

  VaccinationDecisions choose(int sourceId) {
    if (!entries.any((entry) => entry.id == sourceId)) {
      throw ArgumentError.value(sourceId, 'sourceId');
    }
    return _respond(sourceId);
  }

  VaccinationDecisions skip() => _respond(null);

  VaccinationDecisions _respond(int? sourceId) => VaccinationDecisions._(
    duplicate: _duplicate,
    forecast: (question: this, sourceId: sourceId),
  );
}

class VaccinationDecisions {
  const VaccinationDecisions() : _duplicate = null, _forecast = null;

  const VaccinationDecisions._({
    VaccinationDuplicateQuestion? duplicate,
    ({VaccinationForecastQuestion question, int? sourceId})? forecast,
  }) : _duplicate = duplicate,
       _forecast = forecast;

  final VaccinationDuplicateQuestion? _duplicate;
  final ({VaccinationForecastQuestion question, int? sourceId})? _forecast;

  bool get hasDuplicateApproval => _duplicate != null;
  bool get hasForecastAnswer => _forecast != null;

  bool approvesDuplicates(VaccinationDuplicateQuestion question) =>
      _duplicate?._matches(question) ?? false;

  /// A null answer means unanswered or expired. An answer with a null source
  /// means the person explicitly chose to continue without a link.
  ({int? sourceId})? answerToForecast(VaccinationForecastQuestion question) {
    final response = _forecast;
    return response != null && response.question._matches(question)
        ? (sourceId: response.sourceId)
        : null;
  }
}

Object _version(Vaccination entry) => (
  entry.petId,
  entry.id,
  entry.name,
  entry.appliedOn,
  entry.nextDueOn,
  entry.notes,
);
