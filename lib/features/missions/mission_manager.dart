import 'dart:math' as math;
import 'mission_config.dart';
import 'mission_progress.dart';
import '../objectives/objective_models.dart';
import '../objectives/objective_state.dart';

class MissionManager {
  MissionManager({this.configs = MissionConfig.defaults});
  final List<MissionConfig> configs;
  MissionConfig config(MissionType type) =>
      configs.firstWhere((c) => c.type == type);
  ObjectiveState beginRun(ObjectiveState s) {
    var cursor = s.cursor, next = s.nextInstance;
    final list = <MissionProgress>[];
    final retained = s.missions
        .where((m) => !m.progress.claimed)
        .map((m) => m.type)
        .toSet();
    for (final m in s.missions) {
      if (m.progress.claimed) {
        var c = configs[cursor++ % configs.length];
        for (var i = 0; i < configs.length && retained.contains(c.type); i++) {
          c = configs[cursor++ % configs.length];
        }
        retained.add(c.type);
        list.add(
          MissionProgress(
            '${s.epoch}:${next++}',
            c.type,
            const ObjectiveProgress(),
          ),
        );
      } else {
        final c = config(m.type);
        final reset =
            c.scope == ObjectiveScope.run && !m.progress.complete(c.target);
        list.add(
          MissionProgress(
            m.instanceId,
            m.type,
            reset ? const ObjectiveProgress() : m.progress,
          ),
        );
      }
    }
    return s.copyWith(missions: list, cursor: cursor, nextInstance: next);
  }

  List<MissionProgress> update(
    List<MissionProgress> current,
    Map<ObjectiveMetric, double> values,
    Map<ObjectiveMetric, double> delta,
  ) => [for (final m in current) _update(m, values, delta)];
  MissionProgress _update(
    MissionProgress m,
    Map<ObjectiveMetric, double> values,
    Map<ObjectiveMetric, double> delta,
  ) {
    final c = config(m.type);
    if (m.progress.claimed || m.progress.complete(c.target)) return m;
    final value = c.scope == ObjectiveScope.run
        ? math.max(m.progress.value, values[c.metric] ?? 0)
        : m.progress.value + (delta[c.metric] ?? 0);
    return MissionProgress(
      m.instanceId,
      m.type,
      ObjectiveProgress(value: value.clamp(0, c.target)),
    );
  }
}
