import 'dart:math' as math;
import 'achievement_config.dart';
import '../objectives/objective_models.dart';

class AchievementManager {
  AchievementManager({this.configs = AchievementConfig.defaults});
  final List<AchievementConfig> configs;
  Map<AchievementType, ObjectiveProgress> update(
    Map<AchievementType, ObjectiveProgress> current,
    Map<ObjectiveMetric, double> values,
    Map<ObjectiveMetric, double> delta,
    int lifetimeEras,
  ) {
    return {
      for (final c in configs)
        c.type: _advance(
          c,
          current[c.type] ?? const ObjectiveProgress(),
          values,
          delta,
          lifetimeEras,
        ),
    };
  }

  ObjectiveProgress _advance(
    AchievementConfig c,
    ObjectiveProgress p,
    Map<ObjectiveMetric, double> values,
    Map<ObjectiveMetric, double> delta,
    int eras,
  ) {
    if (p.claimed || p.complete(c.target)) return p;
    final value =
        c.metric == ObjectiveMetric.eras && c.scope == ObjectiveScope.lifetime
        ? eras.toDouble()
        : c.scope == ObjectiveScope.run
        ? math.max(p.value, values[c.metric] ?? 0)
        : p.value + (delta[c.metric] ?? 0);
    return ObjectiveProgress(value: value.clamp(0, c.target));
  }

  Map<AchievementType, ObjectiveProgress> seed(
    Map<AchievementType, ObjectiveProgress> current,
    Map<ObjectiveMetric, double> totals,
  ) => {
    for (final c in configs)
      c.type: ObjectiveProgress(
        value: math
            .max(current[c.type]?.value ?? 0, totals[c.metric] ?? 0)
            .clamp(0, c.target),
        claimed: current[c.type]?.claimed ?? false,
      ),
  };
}
