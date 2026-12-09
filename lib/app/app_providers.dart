import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/database_connection.dart';
import '../features/appearance/data/drift_appearance_repository.dart';
import '../features/appearance/domain/appearance_repository.dart';
import '../features/home/data/drift_home_repository.dart';
import '../features/home/domain/home_repository.dart';
import '../features/startup/data/drift_storage_access.dart';
import '../features/startup/domain/storage_access.dart';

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

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return DriftHomeRepository(ref.watch(databaseSessionProvider).open);
});
