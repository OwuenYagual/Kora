import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/database_connection.dart';
import '../features/appearance/data/drift_appearance_repository.dart';
import '../features/appearance/domain/appearance_repository.dart';
import '../features/pets/data/drift_pet_repository.dart';
import '../features/pets/data/platform_pet_photo_source.dart';
import '../features/pets/domain/pet_photo_source.dart';
import '../features/pets/domain/pet_repository.dart';
import '../features/startup/data/drift_storage_access.dart';
import '../features/startup/domain/storage_access.dart';
import '../features/vaccinations/data/drift_vaccination_repository.dart';
import '../features/vaccinations/domain/vaccination_repository.dart';

final databaseSessionProvider = Provider<DatabaseSession>((ref) {
  final session = DatabaseSession();
  ref.onDispose(session.close);
  return session;
});

final storageAccessProvider = Provider<StorageAccess>((ref) {
  final session = ref.watch(databaseSessionProvider);
  return DriftStorageAccess(session.open, releaseDatabase: session.release);
});

final appearanceRepositoryProvider = Provider<AppearanceRepository>((ref) {
  return DriftAppearanceRepository(ref.watch(databaseSessionProvider).open);
});

final petRepositoryProvider = Provider<PetRepository>((ref) {
  return DriftPetRepository(
    ref.watch(databaseSessionProvider).open,
    countGraphemes: (text) => text.characters.length,
    localToday: DateTime.now,
  );
});

final petPhotoSourceProvider = Provider<PetPhotoSource>((ref) {
  return const PlatformPetPhotoSource();
});

final vaccinationRepositoryProvider = Provider<VaccinationRepository>((ref) {
  return DriftVaccinationRepository(
    ref.watch(databaseSessionProvider).open,
    countGraphemes: (text) => text.characters.length,
    localToday: DateTime.now,
  );
});
