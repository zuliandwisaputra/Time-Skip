import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/missions/mission_config.dart';
import 'package:time_skip/features/missions/mission_progress.dart';
import 'package:time_skip/features/missions/mission_manager.dart';
import 'package:time_skip/features/achievements/achievement_config.dart';
import 'package:time_skip/features/objectives/objective_models.dart';
import 'package:time_skip/features/objectives/objective_state.dart';
import 'package:time_skip/features/objectives/run_objective_tracker.dart';
import 'package:time_skip/features/game/models/game_event.dart';
import 'package:time_skip/features/game/models/run_result.dart';
import 'package:time_skip/features/game/systems/gameplay_events.dart';
import 'package:time_skip/models/player_progress.dart';
import 'package:time_skip/models/game_settings.dart';
import '../progression/progression_test.dart' show loaded;
import '../progression/test_storage.dart';

const all = RunMetrics(
  distance: 10000,
  seconds: 300,
  score: 60000,
  shards: 10000,
  shifts: 10,
  portals: 50,
  rewinds: 1,
  eras: {'prehistoric', 'modern', 'cyber'},
  powers: {'magnet', 'boost', 'rewind'},
  cleanDistance: 2000,
  combo: true,
  brokenEntries: 1,
  brokenDistance: 1000,
  brokenShards: 100,
  brokenShifts: 3,
);
GameEvent event(int n, RunMetrics m) => GameEvent(n, GameEventType.progress, m);
void main() {
  test('default three active missions and fourteen permanent achievements', () {
    final s = ObjectiveState();
    expect(s.missions.length, 3);
    expect(s.missions.map((m) => m.type), [
      MissionType.runDistance,
      MissionType.collectShards,
      MissionType.timeShift,
    ]);
    expect(AchievementConfig.defaults.length, 14);
    expect(
      s.missions.every((m) => m.progress.value == 0 && !m.progress.claimed),
      true,
    );
  });
  for (final c in MissionConfig.defaults) {
    test(
      '${c.type} configurable objective caps progress and completes once',
      () {
        final t = RunObjectiveTracker(
          ObjectiveState(
            missions: [
              MissionProgress('0:0', c.type, const ObjectiveProgress()),
            ],
          ),
        );
        expect(
          t
              .consume(event(1, const RunMetrics()))
              .where((n) => n.title == 'MISSION COMPLETE'),
          isEmpty,
        );
        final notices = t.consume(event(2, all));
        expect(t.state.missions.single.progress.value, c.target);
        expect(
          notices.where((n) => n.title == 'MISSION COMPLETE'),
          hasLength(1),
        );
        expect(t.consume(event(3, all)), isEmpty);
        expect(t.consume(event(2, all)), isEmpty);
      },
    );
  }
  test(
    'partial values, duplicate events and rewind never inflate lifetime progress',
    () {
      final t = RunObjectiveTracker(ObjectiveState());
      t.consume(
        event(1, const RunMetrics(distance: 700, shards: 70, shifts: 3)),
      );
      t.consume(
        event(1, const RunMetrics(distance: 900, shards: 100, shifts: 4)),
      );
      t.consume(
        event(2, const RunMetrics(distance: 600, shards: 70, shifts: 2)),
      );
      t.consume(
        event(3, const RunMetrics(distance: 800, shards: 80, shifts: 4)),
      );
      expect(t.state.missions.map((m) => m.progress.value), [800, 80, 4]);
      final next = RunObjectiveTracker(MissionManager().beginRun(t.state));
      expect(next.state.missions.map((m) => m.progress.value), [0, 80, 4]);
      next.consume(
        event(1, const RunMetrics(distance: 600, shards: 100, shifts: 3)),
      );
      expect(next.state.missions.map((m) => m.progress.value), [600, 180, 7]);
    },
  );
  test(
    'achievement milestones do not unlock early; all unlock at correct conditions',
    () {
      final t = RunObjectiveTracker(ObjectiveState());
      expect(
        t.consume(
          event(
            1,
            const RunMetrics(
              distance: 999,
              shards: 199,
              cleanDistance: 1999,
              eras: {'modern', 'cyber'},
            ),
          ),
        ),
        isEmpty,
      );
      final notices = t.consume(event(2, all));
      expect(
        notices.where((n) => n.title == 'ACHIEVEMENT UNLOCKED'),
        hasLength(14),
      );
      expect(
        t.state.achievements.entries.every(
          (e) => e.value.complete(
            AchievementConfig.defaults
                .firstWhere((c) => c.type == e.key)
                .target,
          ),
        ),
        true,
      );
      expect(t.consume(event(3, all)), isEmpty);
    },
  );
  test(
    'lifetime eras span runs but era master and power user require one run',
    () {
      var t = RunObjectiveTracker(
        ObjectiveState(
          missions: [
            const MissionProgress(
              '0:0',
              MissionType.powerUser,
              ObjectiveProgress(),
            ),
          ],
        ),
      );
      t.consume(
        event(
          1,
          const RunMetrics(
            eras: {'modern', 'cyber'},
            powers: {'magnet', 'boost'},
          ),
        ),
      );
      t = RunObjectiveTracker(MissionManager().beginRun(t.state));
      t.consume(
        event(1, const RunMetrics(eras: {'prehistoric'}, powers: {'rewind'})),
      );
      expect(t.state.achievements[AchievementType.timeTraveler]!.value, 3);
      expect(t.state.achievements[AchievementType.eraMaster]!.value, 2);
      expect(t.state.missions.single.progress.value, 1);
      expect(t.state.achievements[AchievementType.powerTrip]!.value, 0);
    },
  );
  test('deterministic rotation replaces only claimed slots on next run', () {
    final t = RunObjectiveTracker(ObjectiveState());
    t.consume(event(1, all));
    final claimed = t.state.copyWith(
      missions: [
        for (final m in t.state.missions)
          MissionProgress(
            m.instanceId,
            m.type,
            ObjectiveProgress(value: m.progress.value, claimed: true),
          ),
      ],
    );
    final next = MissionManager().beginRun(claimed);
    expect(next.missions.map((m) => m.type), [
      MissionType.eraTraveler,
      MissionType.survivor,
      MissionType.portalRunner,
    ]);
    expect(
      next.missions
          .map((m) => m.instanceId)
          .toSet()
          .intersection(claimed.missions.map((m) => m.instanceId).toSet()),
      isEmpty,
    );
    expect(
      next.toJson(),
      MissionManager()
          .beginRun(ObjectiveState.fromJson(claimed.toJson()))
          .toJson(),
    );
    expect(next.missions.length, 3);
  });
  test(
    'mission and achievement concurrent claims pay once, persist and do not count as pickups',
    () async {
      final store = MemoryStorage();
      final controller = await loaded(store);
      final id = await controller.beginRun();
      final t = RunObjectiveTracker(controller.progress.objectives);
      t.consume(event(1, all));
      await controller.completeRun(
        id,
        const RunResult(distance: 10000, score: 60000, timeAlive: 300),
        objectives: t.state,
      );
      final mid = t.state.missions.first.instanceId;
      final paid = await Future.wait(
        List.generate(12, (_) => controller.claimMission(mid, 0)),
      );
      expect(paid.where((p) => p), hasLength(1));
      expect(controller.progress.chronoShardWallet, 200);
      final achievements = await Future.wait(
        List.generate(
          12,
          (_) => controller.claimAchievement(AchievementType.runner, 0),
        ),
      );
      expect(achievements.where((p) => p), hasLength(1));
      expect(controller.progress.chronoShardWallet, 450);
      expect(controller.progress.totalShardsCollected, 0);
      final reload = await loaded(store);
      expect(
        reload.progress.objectives.toJson(),
        controller.progress.objectives.toJson(),
      );
      expect(await reload.claimMission(mid, 0), false);
      expect(await reload.claimAchievement(AchievementType.runner, 0), false);
      await reload.beginRun();
      expect(
        reload.progress.objectives.missions.first.type,
        MissionType.eraTraveler,
      );
      expect(await reload.claimMission(mid, 0), false);
    },
  );
  for (final ambiguous in [false, true]) {
    test(
      'claim commit failure $ambiguous remains retryable and never doubles reward',
      () async {
        final store = MemoryStorage();
        final c = await loaded(store);
        final id = await c.beginRun();
        final t = RunObjectiveTracker(c.progress.objectives);
        t.consume(event(1, all));
        await c.completeRun(
          id,
          const RunResult(distance: 1000, score: 10000, timeAlive: 100),
          objectives: t.state,
        );
        store.failWrite = !ambiguous;
        store.throwAfterWrite = ambiguous;
        await expectLater(
          c.claimAchievement(AchievementType.runner, 0),
          throwsA(isA<FileSystemException>()),
        );
        expect(c.progress.chronoShardWallet, 0);
        store.failWrite = false;
        store.throwAfterWrite = false;
        await c.claimAchievement(AchievementType.runner, 0);
        await c.claimAchievement(AchievementType.runner, 0);
        expect((await loaded(store)).progress.chronoShardWallet, 250);
      },
    );
  }
  test(
    'v1 migration preserves wallet characters records settings stats; seeds only known milestones',
    () async {
      final old = PlayerProgress(
        chronoShardWallet: 321,
        bestDistance: 5600,
        bestScore: 60000,
        unlockedCharacterIds: {'kai', 'nova'},
        selectedCharacterId: 'nova',
        totalRuns: 7,
        totalDistance: 10000,
        totalShardsCollected: 1200,
        totalTimeShifts: 3,
        totalPortalsEntered: 52,
        totalRewindsUsed: 1,
        settings: const GameSettings(
          music: false,
          graphics: GraphicsQuality.high,
        ),
      );
      final v1 = old.toJson()
        ..['saveVersion'] = 1
        ..remove('objectives')
        ..remove('totalBrokenTimelineEntries')
        ..remove('bestBrokenTimelineDistance')
        ..remove('totalBrokenTimelineDistance');
      final store = MemoryStorage()..value = jsonEncode(v1);
      final c = await loaded(store);
      final p = c.progress;
      for (final key in v1.keys.where((k) => k != 'saveVersion')) {
        expect(p.toJson()[key], v1[key], reason: key);
      }
      expect(p.totalBrokenTimelineEntries, 0);
      expect(p.bestBrokenTimelineDistance, 0);
      expect(p.totalBrokenTimelineDistance, 0);
      expect(p.objectives.missions.every((m) => m.progress.value == 0), true);
      for (final a in [
        AchievementType.firstSkip,
        AchievementType.runner,
        AchievementType.marathon,
        AchievementType.shardHunter,
        AchievementType.portalWalker,
        AchievementType.backInTime,
      ]) {
        final config = AchievementConfig.defaults.firstWhere(
          (c) => c.type == a,
        );
        expect(p.objectives.achievements[a]!.value, config.target);
      }
      expect(p.objectives.achievements[AchievementType.untouchable]!.value, 0);
      expect(p.objectives.achievements[AchievementType.timeTraveler]!.value, 0);
      await c.claimAchievement(AchievementType.runner, 0);
      expect((jsonDecode(store.value!) as Map)['saveVersion'], 2);
      expect((await loaded(store)).progress.chronoShardWallet, 571);
    },
  );
  test(
    'checkpoint persists progress; reset clears new state and rejects stale claims/checkpoints',
    () async {
      final store = MemoryStorage();
      final c = await loaded(store);
      final id = await c.beginRun();
      final t = RunObjectiveTracker(c.progress.objectives);
      t.consume(event(1, all));
      await c.saveObjectiveProgress(id, t.state);
      final reload = await loaded(store);
      expect(reload.progress.objectives.toJson(), t.state.toJson());
      await reload.updateSettings(const GameSettings(music: false));
      await reload.resetProgress();
      expect(reload.progress.objectives.epoch, 1);
      expect(
        reload.progress.objectives.missions.every((m) => m.progress.value == 0),
        true,
      );
      expect(reload.progress.objectives.achievements, isEmpty);
      expect(reload.progress.settings.music, false);
      expect(
        await reload.claimMission(t.state.missions.first.instanceId, 0),
        false,
      );
      expect(await reload.claimAchievement(AchievementType.runner, 0), false);
      await reload.saveObjectiveProgress(id, t.state);
      expect(reload.progress.chronoShardWallet, 0);
    },
  );
  test(
    'broken reward and statistics settle once and reset correctly',
    () async {
      final store = MemoryStorage();
      final c = await loaded(store);
      final id = await c.beginRun();
      const result = RunResult(
        distance: 6000,
        score: 65000,
        timeAlive: 300,
        collectedShards: 100,
        brokenShardBonus: 25,
        brokenScoreBonus: 2500,
        brokenTimelineEntries: 1,
        brokenTimelineDistance: 1000,
      );
      await c.completeRun(id, result);
      await c.completeRun(id, result);
      final p = (await loaded(store)).progress;
      expect(p.chronoShardWallet, 125);
      expect(p.totalShardsCollected, 100);
      expect(p.totalBrokenTimelineEntries, 1);
      expect(p.bestBrokenTimelineDistance, 1000);
      expect(p.totalBrokenTimelineDistance, 1000);
      await c.resetProgress();
      expect(c.progress.totalBrokenTimelineEntries, 0);
      expect(c.progress.bestBrokenTimelineDistance, 0);
      expect(c.progress.totalBrokenTimelineDistance, 0);
    },
  );
  test(
    'malformed objective save normalizes bounded values and cannot claim incomplete rewards',
    () {
      final s = ObjectiveState.fromJson({
        'missions': [
          {
            'id': '0:5',
            'type': 'runDistance',
            'progress': {'value': -9, 'claimed': true},
          },
        ],
        'achievements': {
          'runner': {'value': 2, 'claimed': true},
          'marathon': {'value': 999999, 'claimed': true},
        },
        'eras': ['invalid', 'cyber', 'cyber'],
      });
      expect(s.missions.length, 3);
      expect(s.missions.first.progress.claimed, false);
      expect(s.achievements[AchievementType.runner]!.claimed, false);
      expect(s.achievements[AchievementType.marathon]!.value, 5000);
      expect(s.eras, {'cyber'});
      expect(ObjectiveState.fromJson(s.toJson()).toJson(), s.toJson());
    },
  );
  test(
    'event cadence is one progress per second plus discrete events, no writes',
    () {
      for (final fps in [30, 60, 120]) {
        final events = <GameEvent>[];
        final source = GameplayEvents()..listener = events.add;
        for (var frame = 0; frame < fps * 30; frame++) {
          source.publish(
            RunMetrics(
              distance: frame * 12 / fps,
              shards: frame >= fps * 2 ? 1 : 0,
            ),
            1 / fps,
          );
        }
        source.publish(
          const RunMetrics(distance: 360, shards: 1),
          0,
          completed: true,
        );
        source.publish(
          const RunMetrics(distance: 360, shards: 1),
          0,
          completed: true,
        );
        expect(
          events.where((e) => e.type == GameEventType.progress),
          hasLength(30),
        );
        expect(
          events.where((e) => e.type == GameEventType.shardCollected),
          hasLength(1),
        );
        expect(
          events.where((e) => e.type == GameEventType.runCompleted),
          hasLength(1),
        );
        expect(events.length, 33);
      }
    },
  );
}
