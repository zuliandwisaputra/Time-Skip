import '../features/objectives/objective_state.dart';
import 'character_config.dart';
import 'game_settings.dart';

/// Immutable permanent state. A run's live simulation never writes these fields.
class PlayerProgress {
  PlayerProgress({
    this.chronoShardWallet = 0,
    this.bestScore = 0,
    this.bestDistance = 0,
    this.selectedCharacterId = 'kai',
    Set<String> unlockedCharacterIds = const {'kai'},
    this.tutorialCompleted = false,
    this.totalRuns = 0,
    this.totalDistance = 0,
    this.totalShardsCollected = 0,
    this.totalTimeShifts = 0,
    this.totalPortalsEntered = 0,
    this.totalRewindsUsed = 0,
    this.totalBrokenTimelineEntries = 0,
    this.bestBrokenTimelineDistance = 0,
    this.totalBrokenTimelineDistance = 0,
    ObjectiveState? objectives,
    this.settings = const GameSettings(),
    this.nextRunId = 1,
    this.activeRunId,
    this.lastCommittedRunId = 0,
  }) : objectives = objectives ?? ObjectiveState(),
       unlockedCharacterIds = Set.unmodifiable({
         ...unlockedCharacterIds,
         'kai',
         'salsa',
       });
  static const saveVersion = 2;
  final ObjectiveState objectives;
  final int totalBrokenTimelineEntries;
  final double bestBrokenTimelineDistance, totalBrokenTimelineDistance;
  final int chronoShardWallet,
      bestScore,
      totalRuns,
      totalShardsCollected,
      totalTimeShifts,
      totalPortalsEntered,
      totalRewindsUsed;
  final double bestDistance, totalDistance;
  final String selectedCharacterId;
  final Set<String> unlockedCharacterIds;
  final bool tutorialCompleted;
  final GameSettings settings;
  final int nextRunId, lastCommittedRunId;
  final int? activeRunId;
  PlayerProgress copyWith({
    int? chronoShardWallet,
    int? bestScore,
    double? bestDistance,
    String? selectedCharacterId,
    Set<String>? unlockedCharacterIds,
    bool? tutorialCompleted,
    int? totalRuns,
    double? totalDistance,
    int? totalShardsCollected,
    int? totalTimeShifts,
    int? totalPortalsEntered,
    int? totalRewindsUsed,
    int? totalBrokenTimelineEntries,
    double? bestBrokenTimelineDistance,
    double? totalBrokenTimelineDistance,
    ObjectiveState? objectives,
    GameSettings? settings,
    int? nextRunId,
    int? activeRunId,
    bool clearActiveRun = false,
    int? lastCommittedRunId,
  }) => PlayerProgress(
    chronoShardWallet: chronoShardWallet ?? this.chronoShardWallet,
    bestScore: bestScore ?? this.bestScore,
    bestDistance: bestDistance ?? this.bestDistance,
    selectedCharacterId: selectedCharacterId ?? this.selectedCharacterId,
    unlockedCharacterIds: unlockedCharacterIds ?? this.unlockedCharacterIds,
    tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
    totalRuns: totalRuns ?? this.totalRuns,
    totalDistance: totalDistance ?? this.totalDistance,
    totalShardsCollected: totalShardsCollected ?? this.totalShardsCollected,
    totalTimeShifts: totalTimeShifts ?? this.totalTimeShifts,
    totalPortalsEntered: totalPortalsEntered ?? this.totalPortalsEntered,
    totalRewindsUsed: totalRewindsUsed ?? this.totalRewindsUsed,
    totalBrokenTimelineEntries:
        totalBrokenTimelineEntries ?? this.totalBrokenTimelineEntries,
    bestBrokenTimelineDistance:
        bestBrokenTimelineDistance ?? this.bestBrokenTimelineDistance,
    totalBrokenTimelineDistance:
        totalBrokenTimelineDistance ?? this.totalBrokenTimelineDistance,
    objectives: objectives ?? this.objectives,
    settings: settings ?? this.settings,
    nextRunId: nextRunId ?? this.nextRunId,
    activeRunId: clearActiveRun ? null : activeRunId ?? this.activeRunId,
    lastCommittedRunId: lastCommittedRunId ?? this.lastCommittedRunId,
  );
  Map<String, Object?> toJson() => {
    'saveVersion': saveVersion,
    'chronoShardWallet': chronoShardWallet,
    'bestScore': bestScore,
    'bestDistance': bestDistance,
    'selectedCharacterId': selectedCharacterId,
    'unlockedCharacterIds': (unlockedCharacterIds.toList()..sort()),
    'tutorialCompleted': tutorialCompleted,
    'totalRuns': totalRuns,
    'totalDistance': totalDistance,
    'totalShardsCollected': totalShardsCollected,
    'totalTimeShifts': totalTimeShifts,
    'totalPortalsEntered': totalPortalsEntered,
    'totalRewindsUsed': totalRewindsUsed,
    'totalBrokenTimelineEntries': totalBrokenTimelineEntries,
    'bestBrokenTimelineDistance': bestBrokenTimelineDistance,
    'totalBrokenTimelineDistance': totalBrokenTimelineDistance,
    'objectives': objectives.toJson(),
    'settings': settings.toJson(),
    'nextRunId': nextRunId,
    'activeRunId': activeRunId,
    'lastCommittedRunId': lastCommittedRunId,
  };
  factory PlayerProgress.fromJson(
    Map data, {
    CharacterCatalog catalog = const CharacterCatalog(),
  }) {
    int integer(String key, [int fallback = 0]) {
      final n = data[key];
      return n is int && n >= 0 && n <= 9007199254740991 ? n : fallback;
    }

    double decimal(String key) {
      final n = data[key];
      return n is num && n.isFinite && n >= 0 && n <= 9007199254740991
          ? n.toDouble()
          : 0;
    }

    final owned = <String>{'kai', 'salsa'};
    final saved = data['unlockedCharacterIds'];
    if (saved is List) {
      owned.addAll(
        saved.whereType<String>().where((id) => catalog.find(id) != null),
      );
    }
    final selected = data['selectedCharacterId'];
    final committed = integer('lastCommittedRunId');
    final active = integer('activeRunId');
    var next = integer('nextRunId', 1);
    if (next <= committed) next = committed + 1;
    if (active >= next) next = active + 1;
    return PlayerProgress(
      chronoShardWallet: integer('chronoShardWallet'),
      bestScore: integer('bestScore'),
      bestDistance: decimal('bestDistance'),
      unlockedCharacterIds: owned,
      selectedCharacterId: selected is String && owned.contains(selected)
          ? selected
          : 'kai',
      tutorialCompleted: data['tutorialCompleted'] == true,
      totalRuns: integer('totalRuns'),
      totalDistance: decimal('totalDistance'),
      totalShardsCollected: integer('totalShardsCollected'),
      totalTimeShifts: integer('totalTimeShifts'),
      totalPortalsEntered: integer('totalPortalsEntered'),
      totalRewindsUsed: integer('totalRewindsUsed'),
      totalBrokenTimelineEntries: integer('totalBrokenTimelineEntries'),
      bestBrokenTimelineDistance: decimal('bestBrokenTimelineDistance'),
      totalBrokenTimelineDistance: decimal('totalBrokenTimelineDistance'),
      objectives: ObjectiveState.fromJson(data['objectives']),
      settings: GameSettings.fromJson(data['settings']),
      nextRunId: next < 1 ? 1 : next,
      activeRunId: active > committed ? active : null,
      lastCommittedRunId: committed,
    );
  }
}
