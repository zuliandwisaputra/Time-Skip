import '../models/collectible_data.dart';

/// Tombstones survive restore, but only within the reachable rewind horizon.
class RewardLedger {
  final Set<(CollectibleType, int)> _collected = {};
  int get length => _collected.length;
  Set<(CollectibleType, int)> get snapshot => Set.unmodifiable(_collected);
  bool contains(CollectibleData item) =>
      _collected.contains((item.type, item.id));
  bool claim(CollectibleData item) => _collected.add((item.type, item.id));
  void prune(Map<CollectibleType, int> minimumSerials) =>
      _collected.removeWhere((key) {
        final serial = key.$1 == CollectibleType.chronoEnergy
            ? -key.$2 - 1
            : key.$2;
        return serial < (minimumSerials[key.$1] ?? 0);
      });
  void clear() => _collected.clear();
}
