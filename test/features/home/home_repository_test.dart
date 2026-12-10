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

  test('only a successful query with no pets confirms empty', () async {
    expect(
      await repository.readRegistryStatus(),
      PetRegistryStatus.confirmedEmpty,
    );
    await database.customStatement(
      "INSERT INTO pets (name, species) VALUES ('Luna', 'cat')",
    );
    expect(
      await repository.readRegistryStatus(),
      PetRegistryStatus.queryFailed,
    );
    await database.customStatement('DELETE FROM pets');
    expect(
      await repository.readRegistryStatus(),
      PetRegistryStatus.confirmedEmpty,
    );
  });

  test('a SQLite select error is a query failure', () async {
    await database.customStatement('DROP TABLE pets');

    expect(
      await repository.readRegistryStatus(),
      PetRegistryStatus.queryFailed,
    );
  });
}
