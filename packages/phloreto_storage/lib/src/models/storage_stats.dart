/// Counts and on-disk sizes for the library's storage.
class StorageStats {
  const StorageStats({
    required this.faceCount,
    required this.personCount,
    required this.namedPersonCount,
    required this.databaseBytes,
    required this.walBytes,
    required this.indexBytes,
  });

  final int faceCount;
  final int personCount;
  final int namedPersonCount;

  /// The main `phloreto.db` file.
  final int databaseBytes;

  /// `phloreto.db-wal` plus `phloreto.db-shm`.
  final int walBytes;

  final int indexBytes;

  @override
  String toString() =>
      'StorageStats(faces: $faceCount, people: $personCount, named: $namedPersonCount, '
      'db: $databaseBytes, wal: $walBytes, index: $indexBytes)';
}
