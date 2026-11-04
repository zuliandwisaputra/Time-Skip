import '../models/game_event.dart';

/// No global bus. The app injects one consumer; no persistence or UI work here.
class GameplayEvents {
  void Function(GameEvent)? listener;
  RunMetrics? _previous;
  int _sequence = 0;
  double _elapsed = 0;
  bool _finished = false;
  void publish(RunMetrics m, double dt, {bool completed = false}) {
    final p = _previous;
    _elapsed += dt;
    final kinds = <GameEventType>[];
    if (p == null) kinds.add(GameEventType.runStarted);
    if (m.shards > (p?.shards ?? 0)) kinds.add(GameEventType.shardCollected);
    if (m.shifts > (p?.shifts ?? 0)) kinds.add(GameEventType.timeShiftUsed);
    if (m.portals > (p?.portals ?? 0)) kinds.add(GameEventType.portalEntered);
    if (m.rewinds > (p?.rewinds ?? 0)) kinds.add(GameEventType.rewindUsed);
    if (m.powers.length > (p?.powers.length ?? 0) ||
        m.combo && !(p?.combo ?? false)) {
      kinds.add(GameEventType.powerUpUsed);
    }
    if (m.eras.length > (p?.eras.length ?? 0)) {
      kinds.add(GameEventType.eraEntered);
    }
    if (m.brokenEntries > (p?.brokenEntries ?? 0)) {
      kinds.add(GameEventType.brokenTimelineEntered);
    }
    if (_elapsed >= 1 - 1e-9) {
      kinds.add(GameEventType.progress);
      _elapsed = (_elapsed - 1).clamp(0, 1);
    }
    if (completed && !_finished) {
      kinds.add(GameEventType.runCompleted);
      _finished = true;
    }
    for (final kind in kinds) {
      listener?.call(GameEvent(++_sequence, kind, m));
    }
    _previous = m;
  }

  void reset() {
    _previous = null;
    _sequence = 0;
    _elapsed = 0;
    _finished = false;
  }
}
