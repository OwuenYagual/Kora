import 'pet_draft.dart';
import 'pet_profile.dart';

abstract interface class PetRepository {
  /// Unreadable rows are counted in the snapshot; query failures are errors.
  Stream<PetListSnapshot> watchList();

  Stream<PetDetailResult> watchById(int id);

  Future<PetWriteResult> create(PetDraft draft);

  Future<PetWriteResult> update(int id, PetDraft draft);
}

class PetListSnapshot {
  PetListSnapshot({
    required Iterable<PetListEntry> entries,
    required this.unreadableCount,
  }) : entries = List.unmodifiable(entries);

  final List<PetListEntry> entries;
  final int unreadableCount;
}

class PetListEntry {
  const PetListEntry({
    required this.summary,
    required this.ordinal,
    required this.groupSize,
  });

  final PetSummary summary;

  /// The one-based position within a group, or null for a unique entry.
  final int? ordinal;
  final int groupSize;
}

sealed class PetDetailResult {
  const PetDetailResult();
}

class PetDetailFound extends PetDetailResult {
  const PetDetailFound(this.profile);

  final PetProfile profile;
}

class PetDetailMissing extends PetDetailResult {
  const PetDetailMissing();
}

class PetDetailUnreadable extends PetDetailResult {
  const PetDetailUnreadable();
}

sealed class PetWriteResult {
  const PetWriteResult();
}

class PetWriteSuccess extends PetWriteResult {
  const PetWriteSuccess(this.id);

  final int id;
}

class PetWriteInvalid extends PetWriteResult {
  const PetWriteInvalid(this.validation);

  final InvalidPetDraft validation;
}

enum PetWriteFailureReason { missing, storage }

class PetWriteFailure extends PetWriteResult {
  const PetWriteFailure(this.reason);

  final PetWriteFailureReason reason;
}
