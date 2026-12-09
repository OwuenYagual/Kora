import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'foundation_tables.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      // A committed schema must already be versioned if opening is interrupted.
      await customStatement('PRAGMA user_version = $schemaVersion');
    }),
  );
}
