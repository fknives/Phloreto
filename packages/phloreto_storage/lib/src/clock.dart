/// Time source used by the storage actions.
abstract interface class Clock {
  int nowMillis();
}

/// Wall-clock implementation.
final class SystemClock implements Clock {
  const SystemClock();

  @override
  int nowMillis() => DateTime.now().millisecondsSinceEpoch;
}
