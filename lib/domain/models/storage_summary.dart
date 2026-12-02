/// Face/person counts and on-disk sizes reported by storage.
class StorageSummary {
  const StorageSummary({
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
  final int databaseBytes;
  final int walBytes;
  final int indexBytes;
}
