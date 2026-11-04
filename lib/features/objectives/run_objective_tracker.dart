import 'dart:math' as math;
import '../game/models/game_event.dart';
import '../missions/mission_manager.dart';
import '../achievements/achievement_manager.dart';
import 'objective_models.dart';
import 'objective_state.dart';

class RunObjectiveTracker {
  RunObjectiveTracker(
    this.state, {
    MissionManager? missions,
    AchievementManager? achievements,
  }) : missions = missions ?? MissionManager(),
       achievements = achievements ?? AchievementManager();
  ObjectiveState state;
  final MissionManager missions;
  final AchievementManager achievements;
  final Map<ObjectiveMetric, double> _high = {};
  int _sequence = 0;
  List<ObjectiveNotice> consume(GameEvent event) {
    if (event.sequence <= _sequence) return const [];
    _sequence = event.sequence;
    final m = event.metrics;
    final values = <ObjectiveMetric, double>{
      ObjectiveMetric.distance: m.distance,
      ObjectiveMetric.seconds: m.seconds,
      ObjectiveMetric.score: m.score.toDouble(),
      ObjectiveMetric.shards: m.shards.toDouble(),
      ObjectiveMetric.shifts: m.shifts.toDouble(),
      ObjectiveMetric.portals: m.portals.toDouble(),
      ObjectiveMetric.rewinds: m.rewinds.toDouble(),
      ObjectiveMetric.eras: m.eras.length.toDouble(),
      ObjectiveMetric.powers: m.powers.length.toDouble(),
      ObjectiveMetric.cleanDistance: m.cleanDistance,
      ObjectiveMetric.combo: m.combo ? 1 : 0,
      ObjectiveMetric.brokenEntries: m.brokenEntries.toDouble(),
      ObjectiveMetric.brokenDistance: m.brokenDistance,
      ObjectiveMetric.brokenShards: m.brokenShards.toDouble(),
      ObjectiveMetric.brokenShifts: m.brokenShifts.toDouble(),
    };
    final delta = <ObjectiveMetric, double>{};
    for (final e in values.entries) {
      delta[e.key] = math.max(0, e.value - (_high[e.key] ?? 0));
      _high[e.key] = math.max(e.value, _high[e.key] ?? 0);
    }
    final old = state;
    final eras = {...state.eras, ...m.eras};
    state = state.copyWith(
      missions: missions.update(state.missions, values, delta),
      achievements: achievements.update(
        state.achievements,
        values,
        delta,
        eras.length,
      ),
      eras: eras,
    );
    final notices = <ObjectiveNotice>[];
    for (var i = 0; i < state.missions.length; i++) {
      final p = state.missions[i], c = missions.config(p.type);
      if (p.progress.complete(c.target) &&
          !old.missions[i].progress.complete(c.target)) {
        notices.add(ObjectiveNotice(p.instanceId, 'MISSION COMPLETE', c.title));
      }
    }
    for (final c in achievements.configs) {
      if (state.achievements[c.type]!.complete(c.target) &&
          !(old.achievements[c.type]?.complete(c.target) ?? false)) {
        notices.add(
          ObjectiveNotice(c.type.name, 'ACHIEVEMENT UNLOCKED', c.title),
        );
      }
    }
    return notices;
  }
}
