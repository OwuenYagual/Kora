import 'pet_registry_status.dart';

abstract interface class HomeRepository {
  Future<PetRegistryStatus> readRegistryStatus();
}
