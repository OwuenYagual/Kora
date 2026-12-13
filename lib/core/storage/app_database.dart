import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'foundation_tables.drift', 'pet_tables.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      // A committed schema must already be versioned if opening is interrupted.
      await customStatement('PRAGMA user_version = $schemaVersion');
    }),
    onUpgrade: (migrator, from, to) async {
      if (from != 1 || to != 2) {
        throw StateError('Unsupported database migration from $from to $to');
      }
      await transaction(() async {
        await _validateV1();
        await migrator.createTable(pets);
        await customStatement('DROP TABLE initial_registry_state');
        await customStatement('PRAGMA user_version = $to');
      });
    },
  );

  Future<void> _validateV1() async {
    // Use the stored v1 Drift definitions: table_info omits CHECK constraints.
    const v1Tables = {
      'storage_probe':
          'CREATE TABLE "storage_probe" ('
          '"id" INTEGER PRIMARY KEY CHECK (id = 1), '
          '"probe_bit" INTEGER NOT NULL CHECK (probe_bit IN (0, 1)))',
      'appearance_preference':
          'CREATE TABLE "appearance_preference" ('
          '"id" INTEGER PRIMARY KEY CHECK (id = 1), '
          '"mode" TEXT NOT NULL, "updated_at_utc_ms" INTEGER NOT NULL)',
      'initial_registry_state':
          'CREATE TABLE "initial_registry_state" ('
          '"id" INTEGER PRIMARY KEY CHECK (id = 1), '
          '"state" TEXT NOT NULL CHECK (state = \'empty\'))',
    };
    final tables = await customSelect(
      "SELECT name, sql FROM sqlite_schema WHERE type = 'table' "
      "AND name NOT GLOB 'sqlite_*'",
    ).get();
    final definitions = {
      for (final row in tables)
        row.read<String>('name'): row.read<String>('sql'),
    };
    if (definitions.length != v1Tables.length) {
      throw StateError('Unrecognized v1 database tables');
    }
    for (final MapEntry(key: table, value: expected) in v1Tables.entries) {
      if (definitions[table] != expected) {
        throw StateError('Unrecognized v1 table structure: $table');
      }
    }

    final probe = await customSelect('SELECT id, probe_bit FROM storage_probe')
        .get();
    if (probe case [QueryRow(data: {'id': 1, 'probe_bit': 0 || 1})]) {
      final registry = await customSelect(
        'SELECT id, state FROM initial_registry_state',
      ).get();
      if (registry case [QueryRow(data: {'id': 1, 'state': 'empty'})]) {
        return;
      }
      throw StateError('Invalid v1 registry marker');
    }
    throw StateError('Invalid v1 storage probe');
  }
}
