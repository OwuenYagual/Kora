enum StorageAccessResult { confirmed, readUnavailable, writeUnavailable }

abstract interface class StorageAccess {
  Future<StorageAccessResult> check();

  /// Releases the connection from an access check that was not accepted.
  Future<void> release();
}
