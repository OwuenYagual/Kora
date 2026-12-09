import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart';

import '../../../core/storage/app_database.dart';
import '../domain/storage_access.dart';

class DriftStorageAccess implements StorageAccess {
  const DriftStorageAccess(
    this._openDatabase, {
    required Future<void> Function() releaseDatabase,
  }) : _releaseDatabase = releaseDatabase;

  final Future<AppDatabase> Function() _openDatabase;
  final Future<void> Function() _releaseDatabase;

  @override
  Future<void> release() => _releaseDatabase();

  @override
  Future<StorageAccessResult> check() async {
    final AppDatabase db;
    try {
      db = await _openDatabase();
      final probe = await (db.select(
        db.storageProbe,
      )..where((row) => row.id.equals(1))).getSingleOrNull();
      if (probe == null || (probe.probeBit != 0 && probe.probeBit != 1)) {
        return StorageAccessResult.readUnavailable;
      }
    } catch (error) {
      // The first read can also create the schema on a new installation.
      return _isWriteFailure(error)
          ? StorageAccessResult.writeUnavailable
          : StorageAccessResult.readUnavailable;
    }

    try {
      await db.transaction(() async {
        final changed = await db.customUpdate(
          'UPDATE storage_probe SET probe_bit = 1 - probe_bit WHERE id = 1',
          updates: {db.storageProbe},
        );
        if (changed != 1) throw StateError('Expected one updated probe row');
      });
      return StorageAccessResult.confirmed;
    } catch (_) {
      return StorageAccessResult.writeUnavailable;
    }
  }

  static bool _isWriteFailure(Object? error) => switch (error) {
    // SQLite primary result codes SQLITE_READONLY and SQLITE_FULL.
    SqliteException(resultCode: 8 || 13) => true,
    DriftRemoteException(:final remoteCause) => _isWriteFailure(remoteCause),
    CouldNotRollBackException(:final cause) => _isWriteFailure(cause),
    DriftWrappedException(:final cause) => _isWriteFailure(cause),
    _ => false,
  };
}
