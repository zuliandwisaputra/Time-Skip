import '../objectives/objective_models.dart';
import '../objectives/objective_state.dart';
import '../objectives/run_objective_tracker.dart';
import '../missions/mission_manager.dart';
import '../missions/mission_progress.dart';
import '../achievements/achievement_manager.dart';
import '../achievements/achievement_config.dart';
import '../game/models/game_event.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../../models/character_config.dart';
import '../../models/game_settings.dart';
import '../../models/player_progress.dart';
import '../../services/save_service.dart';
import '../game/models/run_result.dart';

class RunSettlement {
  const RunSettlement({
    required this.committed,
    required this.newBest,
    required this.progress,
  });
  final bool committed, newBest;
  final PlayerProgress progress;
}

/// Serialized, write-before-publish local transactions. Never invoked per frame.
class ProgressionController extends ChangeNotifier {
  ProgressionController(
    this.saveService, {
    this.catalog = const CharacterCatalog(),
  });
  final MissionManager missions = MissionManager();
  final AchievementManager achievements = AchievementManager();
  final SaveService saveService;
  final CharacterCatalog catalog;
  PlayerProgress _progress = PlayerProgress();
  PlayerProgress get progress => _progress;
  CharacterConfig get selectedCharacter =>
      catalog.find(_progress.selectedCharacterId) ?? catalog.initial;
  Future<void> _tail = Future.value();
  bool _disposed = false;
  int _pending = 0;
  bool get busy => _pending > 0;
  bool loaded = false;
  String? error;
  void _publish() {
    if (!_disposed) notifyListeners();
  }

  Future<T> _transaction<T>(Future<T> Function() operation) {
    final done = Completer<T>();
    _pending++;
    _publish();
    _tail = _tail.then((_) async {
      try {
        final result = await operation();
        error = null;
        done.complete(result);
      } catch (e, stack) {
        error = 'Could not save progress. Please try again.';
        done.completeError(e, stack);
      } finally {
        _pending--;
        _publish();
      }
    });
    return done.future;
  }

  Future<void> initialize() => _transaction(() async {
    if (loaded) return;
    var p = await saveService.load();
    // Live runs are not resumed after process death; no uncompleted reward is paid.
    if (p.activeRunId != null) {
      p = p.copyWith(clearActiveRun: true);
      await saveService.save(p);
    }
    p = p.copyWith(
      objectives: p.objectives.copyWith(
        achievements: achievements.seed(p.objectives.achievements, {
          ObjectiveMetric.distance: p.bestDistance,
          ObjectiveMetric.shards: p.totalShardsCollected.toDouble(),
          ObjectiveMetric.shifts: p.totalTimeShifts.toDouble(),
          ObjectiveMetric.portals: p.totalPortalsEntered.toDouble(),
          ObjectiveMetric.rewinds: p.totalRewindsUsed.toDouble(),
          ObjectiveMetric.brokenEntries: p.totalBrokenTimelineEntries
              .toDouble(),
          ObjectiveMetric.brokenDistance: p.bestBrokenTimelineDistance,
        }),
      ),
    );
    _progress = p;
    loaded = true;
  });
  Future<void> _commit(PlayerProgress next) async {
    await saveService.save(next);
    _progress = next;
  }

  Future<int> beginRun() => _transaction(() async {
    if (!loaded) throw StateError('Progress is not loaded');
    if (_progress.activeRunId != null) return _progress.activeRunId!;
    final id = _progress.nextRunId;
    await _commit(
      _progress.copyWith(
        activeRunId: id,
        nextRunId: id + 1,
        objectives: missions.beginRun(_progress.objectives),
      ),
    );
    return id;
  });
  Future<RunSettlement> completeRun(
    int id,
    RunResult result, {
    ObjectiveState? objectives,
  }) => _transaction(() async {
    final p = _progress;
    if (p.activeRunId != id || id <= p.lastCommittedRunId) {
      return RunSettlement(committed: false, newBest: false, progress: p);
    }
    if (!result.distance.isFinite ||
        result.distance < 0 ||
        result.score < 0 ||
        result.collectedShards < 0 ||
        result.totalTimeShifts < 0 ||
        result.totalPortalsEntered < 0 ||
        result.totalRewindsUsed < 0 ||
        result.brokenShardBonus < 0 ||
        result.brokenScoreBonus < 0 ||
        result.brokenTimelineEntries < 0 ||
        !result.brokenTimelineDistance.isFinite ||
        result.brokenTimelineDistance < 0) {
      throw ArgumentError('Invalid run result');
    }
    if (objectives == null) {
      final tracker = RunObjectiveTracker(p.objectives);
      tracker.consume(
        GameEvent(
          1,
          GameEventType.runCompleted,
          result.objectiveMetrics ??
              RunMetrics(
                distance: result.distance,
                score: result.score,
                shards: result.collectedShards,
                shifts: result.totalTimeShifts,
                portals: result.totalPortalsEntered,
                rewinds: result.totalRewindsUsed,
                brokenEntries: result.brokenTimelineEntries,
                brokenDistance: result.brokenTimelineDistance,
              ),
        ),
      );
      objectives = tracker.state;
    }
    final best = result.distance > p.bestDistance || result.score > p.bestScore;
    final next = p.copyWith(
      chronoShardWallet: p.chronoShardWallet + result.walletReward,
      bestDistance: math.max(p.bestDistance, result.distance),
      bestScore: math.max(p.bestScore, result.score),
      totalRuns: p.totalRuns + 1,
      totalDistance: p.totalDistance + result.distance,
      totalShardsCollected: p.totalShardsCollected + result.collectedShards,
      totalTimeShifts: p.totalTimeShifts + result.totalTimeShifts,
      totalPortalsEntered: p.totalPortalsEntered + result.totalPortalsEntered,
      totalRewindsUsed: p.totalRewindsUsed + result.totalRewindsUsed,
      totalBrokenTimelineEntries:
          p.totalBrokenTimelineEntries + result.brokenTimelineEntries,
      bestBrokenTimelineDistance: math.max(
        p.bestBrokenTimelineDistance,
        result.brokenTimelineDistance,
      ),
      totalBrokenTimelineDistance:
          p.totalBrokenTimelineDistance + result.brokenTimelineDistance,
      objectives: objectives,
      lastCommittedRunId: id,
      clearActiveRun: true,
    );
    await _commit(next);
    return RunSettlement(committed: true, newBest: best, progress: next);
  });
  Future<void> saveObjectiveProgress(int runId, ObjectiveState state) =>
      _transaction(() async {
        if (_progress.activeRunId == runId &&
            state.epoch == _progress.objectives.epoch) {
          await _commit(_progress.copyWith(objectives: state));
        }
      });
  Future<bool> claimMission(
    String instanceId,
    int epoch,
  ) => _transaction(() async {
    final p = _progress, state = p.objectives;
    if (state.epoch != epoch || p.activeRunId != null) return false;
    final matches = state.missions.where((m) => m.instanceId == instanceId);
    if (matches.isEmpty) return false;
    final mission = matches.first, config = missions.config(mission.type);
    if (mission.progress.claimed || !mission.progress.complete(config.target)) {
      return false;
    }
    await _commit(
      p.copyWith(
        chronoShardWallet: p.chronoShardWallet + config.reward,
        objectives: state.copyWith(
          missions: [
            for (final m in state.missions)
              m.instanceId == instanceId
                  ? MissionProgress(
                      m.instanceId,
                      m.type,
                      ObjectiveProgress(value: m.progress.value, claimed: true),
                    )
                  : m,
          ],
        ),
      ),
    );
    return true;
  });
  Future<bool> claimAchievement(AchievementType type, int epoch) =>
      _transaction(() async {
        final p = _progress, state = p.objectives;
        if (state.epoch != epoch || p.activeRunId != null) return false;
        final config = achievements.configs.firstWhere((c) => c.type == type);
        final progress = state.achievements[type] ?? const ObjectiveProgress();
        if (progress.claimed || !progress.complete(config.target)) return false;
        await _commit(
          p.copyWith(
            chronoShardWallet: p.chronoShardWallet + config.reward,
            objectives: state.copyWith(
              achievements: {
                ...state.achievements,
                type: ObjectiveProgress(value: progress.value, claimed: true),
              },
            ),
          ),
        );
        return true;
      });
  Future<void> abandonRun(int id) => _transaction(() async {
    if (_progress.activeRunId == id) {
      await _commit(_progress.copyWith(clearActiveRun: true));
    }
  });
  Future<bool> unlock(String id) => _transaction(() async {
    final c = catalog.find(id);
    final p = _progress;
    if (c == null ||
        c.unlockCost < 0 ||
        p.unlockedCharacterIds.contains(id) ||
        p.chronoShardWallet < c.unlockCost) {
      return false;
    }
    await _commit(
      p.copyWith(
        chronoShardWallet: p.chronoShardWallet - c.unlockCost,
        unlockedCharacterIds: {...p.unlockedCharacterIds, id},
      ),
    );
    return true;
  });
  Future<bool> select(String id) => _transaction(() async {
    if (!_progress.unlockedCharacterIds.contains(id) ||
        catalog.find(id) == null) {
      return false;
    }
    if (_progress.selectedCharacterId != id) {
      await _commit(_progress.copyWith(selectedCharacterId: id));
    }
    return true;
  });
  Future<void> updateSettings(GameSettings settings) =>
      _transaction(() => _commit(_progress.copyWith(settings: settings)));
  Future<void> completeTutorial() => _transaction(() async {
    if (!_progress.tutorialCompleted) {
      await _commit(_progress.copyWith(tutorialCompleted: true));
    }
  });
  Future<void> resetProgress() => _transaction(
    () => _commit(
      PlayerProgress(
        settings: _progress.settings,
        objectives: ObjectiveState(epoch: _progress.objectives.epoch + 1),
        nextRunId: _progress.nextRunId,
        lastCommittedRunId: _progress.nextRunId - 1,
      ),
    ),
  );
  Future<void> flush() => _tail;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
