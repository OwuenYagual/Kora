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

  Future<VaccinationWriteResult> update(
    int petId,
    Vaccination original,
    VaccinationDraft draft, [
    VaccinationDecisions decisions = const VaccinationDecisions(),
  ]);

  Future<VaccinationWriteResult> delete(
    int petId,
    Vaccination original, [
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

final class VaccinationDeleted extends VaccinationWriteResult {
  const VaccinationDeleted(this.id);

  final int id;
}

final class VaccinationInvalid extends VaccinationWriteResult {
  const VaccinationInvalid(this.errors);

  final VaccinationDraftErrors errors;
}

final class VaccinationConflict extends VaccinationWriteResult {
  const VaccinationConflict([this.current]);

  final Vaccination? current;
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
      if (!sameVaccinationVersion(entry, other.entries[index]) ||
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

class VaccinationLinkEffect {
  const VaccinationLinkEffect({
    required this.source,
    required this.actual,
    required this.restoredDueOn,
    required this.remainingActualOn,
  });

  final Vaccination source;
  final Vaccination actual;
  final String? restoredDueOn;
  final String? remainingActualOn;

  Object get _version => (
    _entryVersion(source),
    _entryVersion(actual),
    restoredDueOn,
    remainingActualOn,
  );
}

final class VaccinationUnlinkQuestion extends VaccinationQuestion {
  VaccinationUnlinkQuestion(
    this.attempt,
    Iterable<VaccinationLinkEffect> effects,
    this.unreadableCount,
    this._duplicate,
  ) : effects = List.unmodifiable(effects);

  final VaccinationAttempt attempt;
  final List<VaccinationLinkEffect> effects;
  final int unreadableCount;
  final VaccinationDuplicateQuestion? _duplicate;

  VaccinationDecisions confirm() =>
      VaccinationDecisions._(duplicate: _duplicate, unlink: this);

  bool _matches(VaccinationUnlinkQuestion other) =>
      attempt == other.attempt &&
      unreadableCount == other.unreadableCount &&
      _sameEffects(effects, other.effects);
}

final class VaccinationDeleteQuestion extends VaccinationQuestion {
  VaccinationDeleteQuestion({
    required this.original,
    required this.ordinal,
    required Iterable<VaccinationLinkEffect> effects,
    required this.unreadableCount,
  }) : effects = List.unmodifiable(effects);

  final Vaccination original;
  final VaccinationOrdinal? ordinal;
  final List<VaccinationLinkEffect> effects;
  final int unreadableCount;
  bool _used = false;

  VaccinationDecisions confirm() => VaccinationDecisions._(deletion: this);

  bool matches(VaccinationDeleteQuestion other) =>
      sameVaccinationVersion(original, other.original) &&
      ordinal == other.ordinal &&
      unreadableCount == other.unreadableCount &&
      _sameEffects(effects, other.effects);
}

bool _sameEffects(
  List<VaccinationLinkEffect> first,
  List<VaccinationLinkEffect> second,
) =>
    first.length == second.length &&
    first.indexed.every(
      (indexed) => indexed.$2._version == second[indexed.$1]._version,
    );

class VaccinationDecisions {
  const VaccinationDecisions()
    : _duplicate = null,
      _forecast = null,
      _unlink = null,
      _deletion = null;

  const VaccinationDecisions._({
    VaccinationDuplicateQuestion? duplicate,
    ({VaccinationForecastQuestion question, int? sourceId})? forecast,
    VaccinationUnlinkQuestion? unlink,
    VaccinationDeleteQuestion? deletion,
  }) : _duplicate = duplicate,
       _forecast = forecast,
       _unlink = unlink,
       _deletion = deletion;

  final VaccinationDuplicateQuestion? _duplicate;
  final ({VaccinationForecastQuestion question, int? sourceId})? _forecast;
  final VaccinationUnlinkQuestion? _unlink;
  final VaccinationDeleteQuestion? _deletion;

  bool get hasDuplicateApproval => _duplicate != null;
  bool get hasForecastAnswer => _forecast != null;
  bool get hasUnlinkApproval => _unlink != null;
  bool get hasDeleteApproval => _deletion != null;

  bool approvesDuplicates(VaccinationDuplicateQuestion question) =>
      _duplicate?._matches(question) ?? false;

  bool approvesUnlink(VaccinationUnlinkQuestion question) =>
      _unlink?._matches(question) ?? false;

  /// A delete confirmation authorizes a single attempt, including failed writes.
  VaccinationDeleteQuestion? takeDeleteApproval() {
    final question = _deletion;
    if (question == null || question._used) return null;
    question._used = true;
    return question;
  }

  /// A null answer means unanswered or expired. An answer with a null source
  /// means the person explicitly chose to continue without a link.
  ({int? sourceId})? answerToForecast(VaccinationForecastQuestion question) {
    final response = _forecast;
    return response != null && response.question._matches(question)
        ? (sourceId: response.sourceId)
        : null;
  }
}

bool sameVaccinationVersion(Vaccination first, Vaccination second) =>
    _entryVersion(first) == _entryVersion(second);

Object _entryVersion(Vaccination entry) => (
  entry.petId,
  entry.id,
  entry.name,
  entry.appliedOn,
  entry.nextDueOn,
  entry.notes,
);
