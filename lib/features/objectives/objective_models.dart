enum ObjectiveScope { run, lifetime }

enum ObjectiveMetric {
  distance,
  shards,
  shifts,
  eras,
  seconds,
  portals,
  powers,
  rewinds,
  score,
  brokenDistance,
  cleanDistance,
  combo,
  brokenEntries,
  brokenShards,
  brokenShifts,
}

class ObjectiveProgress {
  const ObjectiveProgress({this.value = 0, this.claimed = false});
  final double value;
  final bool claimed;
  bool complete(double target) => value >= target;
  Map<String, Object> toJson() => {'value': value, 'claimed': claimed};
  factory ObjectiveProgress.fromJson(Object? raw, double target) {
    final m = raw is Map ? raw : const {};
    final n = m['value'];
    final value = n is num && n.isFinite
        ? n.toDouble().clamp(0.0, target)
        : 0.0;
    return ObjectiveProgress(
      value: value,
      claimed: m['claimed'] == true && value >= target,
    );
  }
}

class ObjectiveNotice {
  const ObjectiveNotice(this.id, this.title, this.name);
  final String id, title, name;
}
