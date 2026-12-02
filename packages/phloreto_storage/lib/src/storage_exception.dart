/// Base exception for storage open/migration/query failures.
class StorageException implements Exception {
  const StorageException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() {
    final suffix = cause == null ? '' : ' ($cause)';
    return 'StorageException: $message$suffix';
  }
}

/// The storage was created by a newer version of Phloreto.
class StorageSchemaTooNewException extends StorageException {
  const StorageSchemaTooNewException(super.message);
}

/// The file exists but is not a Phloreto storage database.
class NotAPhloretoStorageException extends StorageException {
  const NotAPhloretoStorageException(super.message);
}
