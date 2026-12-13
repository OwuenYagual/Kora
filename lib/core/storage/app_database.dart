import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(
  include: {
    'foundation_tables.drift',
    'pet_tables.drift',
    'vaccination_tables.drift',
  },
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      await _finishMigration();
    }),
    onUpgrade: (migrator, from, to) async {
      if (to != 3 || (from != 1 && from != 2)) {
        throw StateError('Unsupported database migration from $from to $to');
      }
      await transaction(() async {
        if (from == 1) {
          await _validateV1();
          await migrator.createTable(pets);
          await customStatement('DROP TABLE initial_registry_state');
        }
        await _validateV2();
        await migrator.createTable(vaccinations);
        await migrator.createTable(vaccinationCompletions);
        await migrator.createIndex(idxVaccinationsPetHistory);
        await _finishMigration();
      });
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final setting = await customSelect('PRAGMA foreign_keys').getSingle();
      if (setting.read<int>('foreign_keys') != 1) {
        throw StateError('Could not enable SQLite foreign keys');
      }
    },
  );

  Future<void> _finishMigration() async {
    final violations = await customSelect('PRAGMA foreign_key_check').get();
    if (violations.isNotEmpty) {
      throw StateError('SQLite foreign key check failed');
    }
    // A committed schema must already be versioned if opening is interrupted.
    await customStatement('PRAGMA user_version = $schemaVersion');
  }

  static const _foundationTables = {
    'storage_probe':
        'CREATE TABLE "storage_probe" ('
        '"id" INTEGER PRIMARY KEY CHECK (id = 1), '
        '"probe_bit" INTEGER NOT NULL CHECK (probe_bit IN (0, 1)))',
    'appearance_preference':
        'CREATE TABLE "appearance_preference" ('
        '"id" INTEGER PRIMARY KEY CHECK (id = 1), '
        '"mode" TEXT NOT NULL, "updated_at_utc_ms" INTEGER NOT NULL)',
  };

  Future<void> _validateV1() async {
    await _validateTables(1, const {
      ..._foundationTables,
      'initial_registry_state':
          'CREATE TABLE "initial_registry_state" ('
          '"id" INTEGER PRIMARY KEY CHECK (id = 1), '
          '"state" TEXT NOT NULL CHECK (state = \'empty\'))',
    });
    await _validateProbe(1);
    final registry = await customSelect(
      'SELECT id, state FROM initial_registry_state',
    ).get();
    if (registry case [QueryRow(data: {'id': 1, 'state': 'empty'})]) {
      return;
    }
    throw StateError('Invalid v1 registry marker');
  }

  Future<void> _validateV2() async {
    // Match the definitions captured in schema_v2.sql, including constraints.
    await _validateTables(2, const {
      ..._foundationTables,
      'pets':
          'CREATE TABLE "pets" ('
          '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
          '"name" TEXT NOT NULL CHECK (length(trim(name)) > 0), '
          """"species" TEXT NOT NULL CHECK (species IN ('dog', 'cat', 'other')), """
          '"other_species" TEXT, "breed" TEXT, '
          """"sex" TEXT CHECK (sex IS NULL OR sex IN ('male', 'female')), """
          """"birth_date" TEXT CHECK (birth_date IS NULL OR birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), """
          '"photo_jpeg" BLOB, "thumbnail_jpeg" BLOB, '
          "CHECK((species = 'other' AND other_species IS NOT NULL AND length(trim(other_species)) > 0)"
          "OR(species != 'other' AND other_species IS NULL)), "
          'CHECK((photo_jpeg IS NULL AND thumbnail_jpeg IS NULL)'
          "OR(typeof(photo_jpeg) = 'blob' AND typeof(thumbnail_jpeg) = 'blob' "
          'AND length(photo_jpeg) > 0 AND length(thumbnail_jpeg) > 0)))',
    });
    await _validateProbe(2);
  }

  Future<void> _validateTables(
    int version,
    Map<String, String> expected,
  ) async {
    final tables = await customSelect(
      "SELECT name, sql FROM sqlite_schema WHERE type = 'table' "
      "AND name NOT GLOB 'sqlite_*'",
    ).get();
    final definitions = {
      for (final row in tables)
        row.read<String>('name'): row.read<String>('sql'),
    };
    if (definitions.length != expected.length) {
      throw StateError('Unrecognized v$version database tables');
    }
    for (final MapEntry(key: table, value: sql) in expected.entries) {
      if (definitions[table] != sql) {
        throw StateError('Unrecognized v$version table structure: $table');
      }
    }
  }

  Future<void> _validateProbe(int version) async {
    final probe = await customSelect('SELECT id, probe_bit FROM storage_probe')
        .get();
    if (probe case [QueryRow(data: {'id': 1, 'probe_bit': 0 || 1})]) {
      return;
    }
    throw StateError('Invalid v$version storage probe');
  }
}
