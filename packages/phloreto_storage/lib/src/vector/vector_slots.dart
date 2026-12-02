import 'dart:math' as math;

/// Live face ids and native slot accounting for one HNSW index.
///
/// hnswlib cannot report which labels are live or whether a label is tombstoned,
/// so the live ids and the slot counters are tracked together.
/// [occupied] counts every allocated slot, tombstones included.
/// The reusable slots are the difference between [occupied] and [liveCount].
///
/// The tracker updates optimistically, before the caller performs the native call.
/// The owner must discard it when that call fails.
class VectorSlots {
  /// Creates a tracker for [capacity] native slots.
  ///
  /// [occupied] and [liveIds] restore a loaded index.
  /// By default the tracker starts empty.
  /// [occupied] must be at least the number of [liveIds].
  VectorSlots({required int capacity, int occupied = 0, Iterable<int> liveIds = const <int>[]})
    : assert(occupied >= 0 && occupied >= liveIds.length, 'occupied must cover the live ids'),
      capacity = math.max(1, capacity),
      occupied = occupied,
      _live = {...liveIds};

  final Set<int> _live;

  /// Native slots that are allocated, including tombstones.
  int occupied;

  /// Native slot capacity: the number of slots hnswlib can currently hold.
  int capacity;

  /// Live (non-deleted) face ids, in ascending order.
  List<int> get liveIds => _live.toList()..sort();

  /// Number of live (non-deleted) vectors.
  int get liveCount => _live.length;

  /// Whether the index holds no live vectors.
  bool get isEmpty => _live.isEmpty;

  bool contains(int id) => _live.contains(id);

  /// Marks [id] as present and returns true when the native index must be resized to [capacity] before the insert.
  bool add(int id) {
    if (_live.contains(id)) return false; // an update replaces the vector in place

    final reusesSlot = _hasReusableSlot;
    final needsResize = !reusesSlot && _isFull;
    _live.add(id);
    if (!reusesSlot) occupied++;
    if (needsResize) {
      capacity = _plannedCapacity;
      return true;
    }
    return false;
  }

  /// Marks [id] as removed and returns true when it was live.
  bool remove(int id) => _live.remove(id);

  /// Drops all tracked ids and slot usage. The index must not be used afterwards.
  void clear() {
    _live.clear();
    occupied = 0;
  }

  /// Slots that are tombstoned and reusable by a later insert.
  bool get _hasReusableSlot => occupied > _live.length;

  /// Every allocated slot is in use, so a new id needs a resize first.
  bool get _isFull => occupied >= capacity;

  /// Capacity after one doubling.
  int get _plannedCapacity => math.max(2, capacity * 2);
}
