/// All Phase D probabilities and safety/reward budgets are tuneable here.
/// Speeds remain MovementConfig.runSpeed / RunnerConfig.maxSpeed.
class ChallengeConfig {
  const ChallengeConfig({
    this.enabled = false,
    this.reactionTime = .55,
    this.recoveryTime = .25,
    this.eventWarning = 1.6,
    this.eventCooldown = 32,
    this.eventRecovery = 2.4,
    this.maxEventDuration = 20,
    this.portalSafetyMargin = 45,
    this.shardsPerMinute = 120,
    this.shardBurst = 18,
    this.rewardRiskMultiplier = 1.5,
    this.profiles = const [
      ChallengeProfile(0, .08, .05, 0, .02, .8, 4.8),
      ChallengeProfile(500, .4, .22, .18, .12, 1, 4.1),
      ChallengeProfile(1500, .65, .40, .28, .22, 1.1, 3.6),
      ChallengeProfile(3000, .85, .58, .36, .30, 1.2, 3.3),
      ChallengeProfile(5000, .95, .70, .42, .35, 1.25, 3.1),
    ],
  }) : assert(reactionTime >= .35),
       assert(recoveryTime >= 0),
       assert(eventWarning >= reactionTime),
       assert(eventCooldown > eventRecovery),
       assert(shardsPerMinute > 0 && shardBurst > 0),
       assert(rewardRiskMultiplier >= 1);
  final bool enabled;
  final double reactionTime,
      recoveryTime,
      eventWarning,
      eventCooldown,
      eventRecovery,
      maxEventDuration,
      portalSafetyMargin,
      shardsPerMinute,
      shardBurst,
      rewardRiskMultiplier;
  final List<ChallengeProfile> profiles;
  ChallengeProfile at(double distance) {
    var previous = profiles.first;
    for (final next in profiles.skip(1)) {
      if (distance < next.distance) {
        final t =
            ((distance - previous.distance) /
                    (next.distance - previous.distance))
                .clamp(0.0, 1.0);
        return previous.blend(next, t);
      }
      previous = next;
    }
    return previous;
  }
}

class ChallengeProfile {
  const ChallengeProfile(
    this.distance,
    this.advanced,
    this.dynamic,
    this.events,
    this.shift,
    this.density,
    this.interval,
  );
  final double distance, advanced, dynamic, events, shift, density, interval;
  ChallengeProfile blend(ChallengeProfile b, double t) {
    double mix(double a, double b) => a + (b - a) * t;
    return ChallengeProfile(
      distance,
      mix(advanced, b.advanced),
      mix(dynamic, b.dynamic),
      mix(events, b.events),
      mix(shift, b.shift),
      mix(density, b.density),
      mix(interval, b.interval),
    );
  }
}
