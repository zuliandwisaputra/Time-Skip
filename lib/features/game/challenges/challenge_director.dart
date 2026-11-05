import 'dart:math' as math;
import '../models/era_type.dart';
import '../models/obstacle_data.dart';
import '../models/obstacle_type.dart';
import '../models/runner_config.dart';
import '../models/spawn_plan.dart';
import '../systems/runner_movement.dart';
import '../systems/simulation_random.dart';
import 'challenge_config.dart';
import 'challenge_pattern.dart';
import 'challenge_obstacles.dart';
import 'route_validator.dart';

class ChallengeSnapshot {
  const ChallengeSnapshot({
    required this.random,
    required this.serial,
    required this.sequence,
    required this.row,
    required this.lane,
    required this.nextDistance,
    required this.nextTime,
    required this.nextEvent,
    required this.eventStart,
    required this.eventEnd,
    required this.pattern,
    required this.event,
    required this.tokens,
    required this.tokenTime,
  });
  final int random, serial, sequence, row, lane;
  final double nextDistance,
      nextTime,
      nextEvent,
      eventStart,
      eventEnd,
      tokens,
      tokenTime;
  final ChallengePattern? pattern;
  final ChallengeEvent? event;
}

/// Bounded era challenge scheduler. One visible row is admitted at a time;
/// subsequent sequence rows retain recovery spacing and get fresh validation.
class ChallengeDirector {
  ChallengeDirector(this.config, this.runner)
    : random = SimulationRandom(runner.spawnSeed ^ 0xD17),
      nextTime = runner.initialGrace,
      nextEvent = config.eventCooldown,
      tokens = config.shardBurst;
  final ChallengeConfig config;
  final RunnerConfig runner;
  final SimulationRandom random;
  int serial = 1000000, sequence = 0, row = 0, lane = 1;
  double nextDistance = 0, nextTime, nextEvent, eventStart = 0, eventEnd = 0;
  double tokens, tokenTime = 0;
  ChallengePattern? pattern;
  ChallengeEvent? event;
  SpawnPlan? lastPlan;
  RouteCertificate? primaryRoute, alternateRoute;
  int rejected = 0, spawned = 0;
  String banner(double now) => event == null || now > eventEnd
      ? ''
      : '${now < eventStart + config.eventWarning ? 'WARNING • ' : ''}${event!.title}';
  double rowGap(RunnerMovement p) => math.max(
    38,
    runner.maxSpeed *
            (config.reactionTime +
                2 * p.config.laneChangeDuration +
                math.max(p.config.jumpDuration, p.config.slideDuration) +
                config.recoveryTime) +
        runner.obstacleDepth +
        runner.playerDepth,
  );
  void boundary(double time) {
    lastPlan = null;
    primaryRoute = null;
    alternateRoute = null;
    pattern = null;
    event = null;
    row = 0;
    eventEnd = 0;
    nextTime = math.max(nextTime, time + config.recoveryTime);
    nextEvent = math.max(nextEvent, time + config.eventCooldown);
  }

  int rewardBudget(double time) {
    tokens = math.min(
      config.shardBurst,
      tokens + math.max(0, time - tokenTime) * config.shardsPerMinute / 60,
    );
    tokenTime = time;
    return tokens.floor();
  }

  void spendRewards(int count) {
    tokens = math.max(0, tokens - count);
  }

  SpawnPlan? update({
    required double time,
    required double distance,
    required EraType era,
    required RunnerMovement player,
    required List<ObstacleData> primary,
    required List<ObstacleData> alternate,
    required bool shiftReady,
    required bool broken,
    required double portalDistance,
    required bool blocked,
    required bool Function(SpawnPlan) admit,
  }) {
    if (!config.enabled) return null;
    if (blocked) {
      boundary(time);
      return null;
    }
    if (event != null &&
        pattern != null &&
        (time > eventEnd ||
            time +
                    runner.spawnDistance / math.max(player.runSpeed, 1) +
                    config.eventRecovery >
                eventStart + config.maxEventDuration)) {
      pattern = null;
      event = null;
      row = 0;
      nextTime = math.max(nextTime, time + config.eventRecovery);
      nextEvent = time + config.eventCooldown;
      return null;
    }
    if (time < nextTime || distance < nextDistance) return null;
    final gap = rowGap(player), profile = config.at(distance);
    if (pattern == null) {
      lane = random.nextInt(3);
      row = 0;
      final canEvent =
          distance >= 500 &&
          time >= nextEvent &&
          portalDistance - distance >
              runner.spawnDistance + gap * 3 + config.portalSafetyMargin;
      if (canEvent && random.nextDouble() < profile.events) {
        final choices = ChallengeEventInfo.forEra(era);
        event = choices[random.nextInt(choices.length)];
        eventStart = time;
        eventEnd =
            time +
            math.min(
              config.maxEventDuration,
              config.eventWarning +
                  gap * 3 / math.max(player.runSpeed, 1) +
                  config.eventRecovery,
            );
        pattern = ChallengePattern.chain;
        nextTime = time + config.eventWarning;
        nextEvent = time + config.eventCooldown;
        return null;
      }
      event = null;
      final dynamicRoll = random.nextDouble(),
          advancedRoll = random.nextDouble(),
          shiftRoll = random.nextDouble();
      if (sequence < 2) {
        pattern = ChallengePattern.single;
      } else if (distance >= 1500 &&
          shiftRoll < profile.shift * (shiftReady ? 1 : .35)) {
        pattern = ChallengePattern.timeShift;
      } else if (dynamicRoll < profile.dynamic) {
        pattern = era == EraType.cyber || era == EraType.modern
            ? (sequence.isEven
                  ? ChallengePattern.movingHazard
                  : ChallengePattern.timedGate)
            : ChallengePattern.movingHazard;
      } else if (advancedRoll < profile.advanced) {
        final choices = distance < 500
            ? [ChallengePattern.doubleBlock]
            : distance < 1500
            ? [
                ChallengePattern.doubleBlock,
                ChallengePattern.jumpSwitch,
                ChallengePattern.slideSwitch,
                ChallengePattern.riskReward,
              ]
            : [
                ChallengePattern.doubleBlock,
                ChallengePattern.jumpSwitch,
                ChallengePattern.slideSwitch,
                ChallengePattern.switchJumpSlide,
                ChallengePattern.riskReward,
                ChallengePattern.chain,
              ];
        pattern = choices[random.nextInt(choices.length)];
      } else {
        pattern = ChallengePattern.single;
      }
    }
    final rows = event == null
        ? ChallengePatterns.catalog[pattern!]!
        : ChallengePatterns.event(event!);
    final spec = rows[row];
    final validator = RouteValidator(config, runner);
    // Try at most three lane placements. No reroll loop and no hidden solution
    // exposed to UI; the player reads the same live obstacles as normal.
    for (var attempt = 0; attempt < 3; attempt++) {
      final safe = (lane + (spec.turn ? row + 1 : 0) + attempt) % 3;
      List<ObstacleData> build(bool other) {
        final result = <ObstacleData>[];
        final route = other ? (safe + 1) % 3 : safe;
        final count = other && pattern == ChallengePattern.timeShift
            ? 1
            : spec.blocks;
        final targets = count == 3
            ? [0, 1, 2]
            : [0, 1, 2].where((v) => v != route).take(count).toList();
        for (var i = 0; i < targets.length; i++) {
          final target = targets[i];
          var type = count == 3
              ? (target == route ? spec.action : ObstacleType.lane)
              : i == 0
              ? spec.action
              : ObstacleType.lane;
          final moving = spec.moving && i == 0 && count < 3;
          final timed = spec.timed && i == 0 && count < 3;
          final selectedEra = broken
              ? EraType.values[(sequence + row + i) % 3]
              : era;
          if (timed && selectedEra == EraType.modern) type = ObstacleType.slide;
          result.add(
            ChallengeObstacles.make(
              era: selectedEra,
              type: type,
              id: other ? -(serial + i) - 1 : serial + i,
              lane: target,
              safeLane: route,
              z: runner.spawnDistance,
              runner: runner,
              pattern: pattern!.name,
              moving: moving,
              timed: timed,
              event: event,
              variant: sequence + row + i + (other ? 1 : 0),
              warning: math.max(
                1.2,
                config.reactionTime +
                    2 * player.config.laneChangeDuration +
                    config.recoveryTime,
              ),
            ),
          );
        }
        return result;
      }

      final a = build(false), b = build(true);
      final routeA = validator.validate(player, [...primary, ...a]);
      final routeB = validator.validate(player, [...alternate, ...b]);
      if (routeA == null || routeB == null) continue;
      final candidate = SpawnPlan(
        a,
        safe,
        runner.spawnDistance / runner.maxSpeed,
        config.reactionTime +
            player.actionRemaining +
            2 * player.config.laneChangeDuration,
        alternate: b,
        pattern: pattern!.name,
        riskLane: spec.blocks == 3 ? safe : a.first.lane,
      );
      if (!admit(candidate)) continue;
      primaryRoute = routeA;
      alternateRoute = routeB;
      lastPlan = candidate;
      serial += math.max(a.length, b.length);
      spawned++;
      row++;
      nextDistance = distance + gap;
      nextTime = time + profile.interval;
      if (row >= rows.length) {
        if (event != null) {
          nextDistance += config.eventRecovery * runner.maxSpeed;
          eventEnd =
              time +
              runner.spawnDistance / math.max(player.runSpeed, 1) +
              config.eventRecovery;
          nextEvent = eventEnd + config.eventCooldown;
        }
        pattern = null;
        row = 0;
        sequence++;
      }
      return candidate;
    }
    rejected++;
    nextTime = time + .2;
    return null;
  }

  ChallengeSnapshot capture() => ChallengeSnapshot(
    random: random.state,
    serial: serial,
    sequence: sequence,
    row: row,
    lane: lane,
    nextDistance: nextDistance,
    nextTime: nextTime,
    nextEvent: nextEvent,
    eventStart: eventStart,
    eventEnd: eventEnd,
    pattern: pattern,
    event: event,
    tokens: tokens,
    tokenTime: tokenTime,
  );
  void restore(ChallengeSnapshot s) {
    random.state = s.random;
    serial = s.serial;
    sequence = s.sequence;
    row = s.row;
    lane = s.lane;
    nextDistance = s.nextDistance;
    nextTime = s.nextTime;
    nextEvent = s.nextEvent;
    eventStart = s.eventStart;
    eventEnd = s.eventEnd;
    pattern = s.pattern;
    event = s.event;
    tokens = s.tokens;
    tokenTime = s.tokenTime;
    lastPlan = null;
    primaryRoute = null;
    alternateRoute = null;
  }

  void reset() {
    restore(
      ChallengeSnapshot(
        random: runner.spawnSeed ^ 0xD17,
        serial: 1000000,
        sequence: 0,
        row: 0,
        lane: 1,
        nextDistance: 0,
        nextTime: runner.initialGrace,
        nextEvent: config.eventCooldown,
        eventStart: 0,
        eventEnd: 0,
        pattern: null,
        event: null,
        tokens: config.shardBurst,
        tokenTime: 0,
      ),
    );
    rejected = 0;
    spawned = 0;
  }
}
