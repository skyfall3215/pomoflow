/// Injectable UTC clock abstraction for deterministic timer and database tests.
abstract class Clock {
  const Clock();

  DateTime nowUtc();
  DateTime nowLocal();
}

class SystemClock extends Clock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  DateTime nowLocal() => DateTime.now();
}
