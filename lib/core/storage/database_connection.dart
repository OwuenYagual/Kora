import 'dart:io';

import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';

class DatabaseSession {
  DatabaseSession({
    Future<Directory> Function() supportDirectory =
        getApplicationSupportDirectory,
  }) : _supportDirectory = supportDirectory;

  final Future<Directory> Function() _supportDirectory;
  Future<AppDatabase>? _connection;
  Future<void>? _closing;

  Future<AppDatabase> open() async {
    _ensureActive();
    return _connection ??= _open();
  }

  Future<AppDatabase> _open() async {
    AppDatabase? db;
    try {
      final directory = await Future.sync(_supportDirectory);
      final file = File.fromUri(directory.uri.resolve('kora.sqlite'));
      final existed = await file.exists();
      _ensureActive();
      db = AppDatabase(
        NativeDatabase.createInBackground(
          file,
          setup: (sqlite) {
            // Drift treats version zero as a request to create the schema.
            if (sqlite.userVersion == 0 &&
                (existed ||
                    sqlite
                        .select('SELECT 1 FROM sqlite_schema LIMIT 1')
                        .isNotEmpty)) {
              throw StateError('Unrecognized unversioned database');
            }
          },
        ),
      );
      // Open eagerly and check the foundation table without reading user data.
      await db
          .customSelect('SELECT id, probe_bit FROM storage_probe LIMIT 0')
          .get();
      _ensureActive();
      return db;
    } catch (_) {
      await db?.close();
      _connection = null;
      rethrow;
    }
  }

  void _ensureActive() {
    if (_closing != null) throw StateError('Database session is closed');
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    final AppDatabase? db;
    try {
      db = await _connection;
    } catch (_) {
      // A failed open already closed its connection.
      return;
    }
    await db?.close();
  }
}
