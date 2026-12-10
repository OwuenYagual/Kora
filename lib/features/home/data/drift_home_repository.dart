import '../../../core/storage/app_database.dart';
import '../domain/home_repository.dart';
import '../domain/pet_registry_status.dart';

class DriftHomeRepository implements HomeRepository {
  const DriftHomeRepository(this._openDatabase);

  final Future<AppDatabase> Function() _openDatabase;

  @override
  Future<PetRegistryStatus> readRegistryStatus() async {
    try {
      final database = await _openDatabase();
      final pet = await database
          .customSelect('SELECT id FROM pets LIMIT 1')
          .getSingleOrNull();
      return pet == null
          ? PetRegistryStatus.confirmedEmpty
          : PetRegistryStatus.queryFailed;
    } catch (_) {
      return PetRegistryStatus.queryFailed;
    }
  }
}
