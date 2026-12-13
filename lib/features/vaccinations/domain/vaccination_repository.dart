import 'vaccination.dart';

abstract interface class VaccinationRepository {
  /// Emits readable history and its unreadable row count. Query failures are
  /// stream errors, distinct from a snapshot with no readable rows.
  Stream<VaccinationSnapshot> watchHistory(int petId);
}
