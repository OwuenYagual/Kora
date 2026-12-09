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
  AppDatabase? _database;
  Future<void>? _releasing;
  Future<void>? _closing;

  Future<AppDatabase> open() async {
    while (_releasing != null) {
      await _releasing;
    }
    _ensureActive();
    return _connection ??= _open();
  }

  Future<AppDatabase> _open() async {
    try {
      final directory = await Future.sync(_supportDirectory);
      final file = File.fromUri(directory.uri.resolve('kora.sqlite'));
      final existed = await file.exists();
      _ensureActive();
      final db = AppDatabase(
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
      _database = db;
      // Open eagerly and check the foundation table without reading user data.
      await db
          .customSelect('SELECT id, probe_bit FROM storage_probe LIMIT 0')
          .get();
      _ensureActive();
      return db;
    } catch (_) {
      await _closeDatabase();
      _connection = null;
      rethrow;
    }
  }

  void _ensureActive() {
    if (_closing != null) throw StateError('Database session is closed');
  }

  /// Closes the current connection while keeping the session reusable.
  Future<void> release() => _releasing ??= _release();

  Future<void> _release() async {
    try {
      try {
        await _connection;
      } catch (_) {
        // Opening may have failed before its connection could be closed.
      }
      await _closeDatabase();
      _connection = null;
    } finally {
      _releasing = null;
    }
  }

  Future<void> _closeDatabase() async {
    await _database?.close();
    _database = null;
  }

  Future<void> close() => _closing ??= release();
}
