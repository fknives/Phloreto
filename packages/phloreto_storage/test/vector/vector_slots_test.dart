import 'package:phloreto_storage/src/vector/vector_slots.dart';
import 'package:test/test.dart';

void main() {
  test('Given no free slot When a new id is added Then growth is signalled', () {
    final slots = VectorSlots(capacity: 2);

    expect(slots.add(1), isFalse);
    expect(slots.add(2), isFalse);

    expect(slots.add(1), isFalse, reason: 'an update shares the existing slot');
    expect(slots.add(3), isTrue);
    expect(slots.capacity, 4, reason: 'the tracker doubles its own capacity');
    expect(slots.occupied, 3, reason: 'the new slot is reserved before the resize');
  });

  test('Given a tombstoned slot When an id is added Then it is reused before growing', () {
    final slots = VectorSlots(capacity: 2)
      ..add(1)
      ..add(2);
    slots.remove(1);

    expect(slots.add(3), isFalse);
    expect(slots.capacity, 2);
    expect(slots.occupied, 2);
    expect(slots.liveCount, 2);
  });

  test('Given a live or dead id When removed Then it reports whether it was live', () {
    final slots = VectorSlots(capacity: 4)..add(1);

    expect(slots.remove(1), isTrue);
    expect(slots.remove(1), isFalse);
    expect(slots.liveCount, 0);
  });

  test('Given restored ids When read Then they are copied and sorted', () {
    final source = {3, 1, 2};
    final slots = VectorSlots(capacity: 8, occupied: 8, liveIds: source);
    source.add(4);

    expect(slots.liveIds, [1, 2, 3]);
    expect(slots.contains(4), isFalse);
    expect(slots.occupied, 8);
  });
}
