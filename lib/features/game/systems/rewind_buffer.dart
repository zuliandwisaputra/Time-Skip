import 'dart:collection';
import '../models/game_snapshot.dart';
import '../models/power_up_config.dart';
import '../models/era_type.dart';

class RewindBuffer {
  RewindBuffer(this.config);
  final PowerUpConfig config;
  final ListQueue<GameSnapshot> _snapshots = ListQueue();
  int get capacity =>
      (config.rewindBufferDuration / config.rewindSnapshotInterval).ceil() + 1;
  int get length => _snapshots.length;
  List<GameSnapshot> get snapshots => List.unmodifiable(_snapshots);
  GameSnapshot? get oldest => _snapshots.isEmpty ? null : _snapshots.first;
  void add(GameSnapshot s) {
    _snapshots.add(s);
    while (_snapshots.length > capacity ||
        (_snapshots.isNotEmpty &&
            s.simulationTime - _snapshots.first.simulationTime >
                config.rewindBufferDuration + 1e-9)) {
      _snapshots.removeFirst();
    }
  }

  GameSnapshot? select(double now, EraType era) {
    final safe = _snapshots
        .where((s) => s.safe && s.era == era && !s.transition.active)
        .toList();
    if (safe.isEmpty) return null;
    final target = now - config.rewindDuration;
    final earlier = safe.where((s) => s.simulationTime <= target + 1e-9);
    return earlier.isNotEmpty ? earlier.last : safe.first;
  }

  void clear() => _snapshots.clear();
}
