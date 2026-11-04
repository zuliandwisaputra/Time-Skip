import 'dart:math';

/// Explicit 32-bit state makes spawn streams restorable in constant space/time.
/// Separate seeded instances keep portal, pickup and obstacle streams independent.
class SimulationRandom implements Random {
  SimulationRandom(int seed) : state = seed & 0xffffffff;
  int state;
  int _next() => state = (1664525 * state + 1013904223) & 0xffffffff;
  @override
  double nextDouble() => _next() / 4294967296.0;
  @override
  int nextInt(int max) {
    if (max <= 0 || max > 0x100000000) {
      throw RangeError.range(max, 1, 0x100000000);
    }
    final limit = 0x100000000 - (0x100000000 % max);
    var value = _next();
    while (value >= limit) {
      value = _next();
    }
    return value % max;
  }

  @override
  bool nextBool() => nextInt(2) == 0;
}
