import '../missions/mission_config.dart';
import '../missions/mission_progress.dart';
import '../achievements/achievement_config.dart';
import 'objective_models.dart';

class ObjectiveState {
  ObjectiveState({
    List<MissionProgress>? missions,
    Map<AchievementType, ObjectiveProgress> achievements = const {},
    Set<String> eras = const {},
    this.cursor = 3,
    this.nextInstance = 3,
    this.epoch = 0,
  }) : missions = List.unmodifiable(
         missions ??
             [
               for (var i = 0; i < 3; i++)
                 MissionProgress(
                   '$epoch:$i',
                   MissionConfig.defaults[i].type,
                   const ObjectiveProgress(),
                 ),
             ],
       ),
       achievements = Map.unmodifiable(achievements),
       eras = Set.unmodifiable(eras);
  final List<MissionProgress> missions;
  final Map<AchievementType, ObjectiveProgress> achievements;
  final Set<String> eras;
  final int cursor, nextInstance, epoch;
  ObjectiveState copyWith({
    List<MissionProgress>? missions,
    Map<AchievementType, ObjectiveProgress>? achievements,
    Set<String>? eras,
    int? cursor,
    int? nextInstance,
  }) => ObjectiveState(
    missions: missions ?? this.missions,
    achievements: achievements ?? this.achievements,
    eras: eras ?? this.eras,
    cursor: cursor ?? this.cursor,
    nextInstance: nextInstance ?? this.nextInstance,
    epoch: epoch,
  );
  Map<String, Object> toJson() => {
    'missions': missions.map((m) => m.toJson()).toList(),
    'achievements': {
      for (final e in achievements.entries) e.key.name: e.value.toJson(),
    },
    'eras': eras.toList(),
    'cursor': cursor,
    'nextInstance': nextInstance,
    'epoch': epoch,
  };
  factory ObjectiveState.fromJson(Object? raw) {
    if (raw is! Map) return ObjectiveState();
    final m = raw;
    int integer(String k, int fallback) =>
        m[k] is int && (m[k] as int) >= 0 && (m[k] as int) < 9007199254740991
        ? m[k] as int
        : fallback;
    final epoch = integer('epoch', 0), cursor = integer('cursor', 3);
    var next = integer('nextInstance', 3);
    final missions = <MissionProgress>[];
    final ids = <String>{};
    final types = <MissionType>{};
    if (m['missions'] is List) {
      for (final entry in (m['missions'] as List).take(3)) {
        if (entry is! Map) continue;
        final matches = MissionConfig.defaults.where(
          (c) => c.type.name == entry['type'],
        );
        if (matches.isEmpty) continue;
        final config = matches.first;
        final id = entry['id'];
        if (id is! String) continue;
        final serial = int.tryParse(id.split(':').last);
        if (serial == null ||
            serial < 0 ||
            serial > 9007199254740990 ||
            id != '$epoch:$serial' ||
            ids.contains(id) ||
            types.contains(config.type)) {
          continue;
        }
        ids.add(id);
        types.add(config.type);
        if (next <= serial) next = serial + 1;
        missions.add(
          MissionProgress(
            id,
            config.type,
            ObjectiveProgress.fromJson(entry['progress'], config.target),
          ),
        );
      }
    }
    for (final c in MissionConfig.defaults) {
      if (missions.length == 3) break;
      if (types.add(c.type)) {
        missions.add(
          MissionProgress(
            '$epoch:${next++}',
            c.type,
            const ObjectiveProgress(),
          ),
        );
      }
    }
    final a = m['achievements'] is Map ? m['achievements'] as Map : const {};
    final eras = m['eras'] is List
        ? (m['eras'] as List)
              .whereType<String>()
              .where((e) => ['prehistoric', 'modern', 'cyber'].contains(e))
              .toSet()
        : <String>{};
    return ObjectiveState(
      missions: missions,
      achievements: {
        for (final c in AchievementConfig.defaults)
          c.type: ObjectiveProgress.fromJson(a[c.type.name], c.target),
      },
      eras: eras,
      cursor: cursor,
      nextInstance: next,
      epoch: epoch,
    );
  }
}
