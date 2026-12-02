/// The directory created inside the selected photo folder.
const String storageDirectoryName = '.phloreto';

/// The database file name inside [storageDirectoryName].
const String databaseFileName = 'phloreto.db';

/// Rebuildable HNSW index file name inside [storageDirectoryName].
const String vectorIndexFileName = 'faces.hnsw';

/// Native slot headroom reserved above the current face count when a vector index is opened,
/// so a few inserts do not trigger a reallocation.
///
/// Also the capacity of a fresh index when the caller does not size it.
const int vectorIndexSlotHeadroom = 1024;

/// Maximum number of nearest faces retrieved for one insert-time grouping step.
const int defaultGroupingCandidateLimit = 128;

/// SQLite `application_id` for a Phloreto storage file: the ASCII bytes 'PHLR'.
const int phloretoApplicationId = 0x50484C52;

/// Current Drift schema version. Bump this with every migration.
const int storageSchemaVersion = 1;

/// Default clustering algorithm identifier stored in `settings`.
const String defaultClusterAlgorithm = 'immich-greedy-v1';
