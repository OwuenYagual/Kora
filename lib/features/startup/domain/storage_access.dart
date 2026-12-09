enum StorageAccessResult { confirmed, readUnavailable, writeUnavailable }

abstract interface class StorageAccess {
  Future<StorageAccessResult> check();
}
