import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/home/data/drift_home_repository.dart';
import 'package:kora/features/home/domain/home_repository.dart';
import 'package:kora/features/home/domain/pet_registry_status.dart';

void main() {
  late AppDatabase database;
  late HomeRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftHomeRepository(() async => database);
    addTearDown(database.close);
  });

  test(
    'retry confirms an empty registry after the missing row is restored',
    () async {
      expect(
        await repository.readRegistryStatus(),
        PetRegistryStatus.confirmedEmpty,
      );

      final registry = database.initialRegistryState;
      final initial = await database.select(registry).getSingle();
      await database.delete(registry).go();
      expect(
        await repository.readRegistryStatus(),
        PetRegistryStatus.queryFailed,
      );
      expect(await database.select(registry).get(), isEmpty);

      await database.into(registry).insert(initial);
      expect(
        await repository.readRegistryStatus(),
        PetRegistryStatus.confirmedEmpty,
      );
    },
  );

  for (final invalidRow in [
    "SET state = 'unknown'",
    "SET state = X'FF'",
    'SET id = 2',
  ]) {
    test('an invalid registry row is a query failure: $invalidRow', () async {
      await database.customStatement('PRAGMA ignore_check_constraints = ON');
      await database.customStatement(
        'UPDATE initial_registry_state $invalidRow',
      );

      expect(
        await repository.readRegistryStatus(),
        PetRegistryStatus.queryFailed,
      );
    });
  }

  test('a SQLite select error is a query failure', () async {
    await database.customStatement('DROP TABLE initial_registry_state');

    expect(
      await repository.readRegistryStatus(),
      PetRegistryStatus.queryFailed,
    );
  });
}
